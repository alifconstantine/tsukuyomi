#!/usr/bin/env bash
# Target Limine bootloader + UKI initramfs + Snapper snapshots.

tsukuyomi_root_cmdline() {
  local root_uuid extra=""
  if [[ " ${TSUKUYOMI_HW_SECTIONS:-} " == *" nvidia "* ]]; then
    extra=" nvidia_drm.modeset=1"
  fi
  if [[ ${TSUKUYOMI_ENCRYPT:-0} == 1 ]]; then
    local luks_uuid
    luks_uuid=$(dev_uuid "$LUKS_PART") || die "could not read LUKS UUID"
    printf 'cryptdevice=UUID=%s:root:allow-discards root=/dev/mapper/root rootflags=subvol=@ rw%s\n' "$luks_uuid" "$extra"
  else
    root_uuid=$(dev_uuid "$ROOT_DEV") || die "could not read root UUID"
    printf 'root=UUID=%s rootflags=subvol=@ rw%s\n' "$root_uuid" "$extra"
  fi
}

tsukuyomi_limine_repoint_default() {
  local conf=$1
  [[ -z ${TSUKUYOMI_DRYRUN:-} && -f $conf ]] || return 0
  local entry_path
  entry_path=$(awk '
    { t = $0; sub(/^[[:space:]]+/, "", t) }
    t ~ /^\/[^\/]/                 { dir = t; sub(/^\/\+?/, "", dir); next }
    t ~ /^\/\/[^\/]/ && dir != "" {
      k = t; sub(/^\/\//, "", k)
      if (k == "Snapshots") next
      print dir "/" k
      exit
    }
  ' "$conf")
  [[ -n $entry_path ]] || return 0
  local tmp
  tmp=$(mktemp)
  awk -v p="$entry_path" '
    /^default_entry:/ { print "default_entry: " p; next }
    { print }
  ' "$conf" >"$tmp"
  mv "$tmp" "$conf"
  log "Limine default_entry set to: %s" "$entry_path"
}

tsukuyomi_bootloader() {
  local cmdline
  cmdline=$(tsukuyomi_root_cmdline)
  log "Limine cmdline: %s" "$cmdline"

  # Deploy /etc/default/limine
  local def_tmpl="$TSUKUYOMI_SHARE/boot/limine/default.conf"
  if [[ -f $def_tmpl ]]; then
    local def_content
    def_content=$(<"$def_tmpl")
    def_content=${def_content//@@CMDLINE@@/$cmdline}
    write_file /mnt/etc/default/limine <<<"$def_content"
  fi

  # Remove any shadowing limine.conf elsewhere on ESP
  run rm -rf /mnt/boot/limine /mnt/boot/EFI/limine/limine.conf

  # Build UKI + initramfs once and update /boot/limine.conf
  if chroot_has limine-update; then
    # Write branding globals only; limine-update invokes limine-install + limine-mkinitcpio once.
    if [[ -f "$TSUKUYOMI_SHARE/boot/limine/limine.conf" ]]; then
      local globals
      globals=$(awk '/^\/[^\/]/{exit} {print}' "$TSUKUYOMI_SHARE/boot/limine/limine.conf")
      write_file /mnt/boot/limine.conf <<<"$globals"
    fi
    log "building UKI & deploying Limine via limine-update"
    run arch-chroot /mnt limine-update
    tsukuyomi_limine_repoint_default /mnt/boot/limine.conf
  elif chroot_has limine-mkinitcpio; then
    if [[ -f "$TSUKUYOMI_SHARE/boot/limine/limine.conf" ]]; then
      local globals
      globals=$(awk '/^\/[^\/]/{exit} {print}' "$TSUKUYOMI_SHARE/boot/limine/limine.conf")
      write_file /mnt/boot/limine.conf <<<"$globals"
    fi
    log "building UKI via limine-mkinitcpio"
    run arch-chroot /mnt limine-mkinitcpio
    tsukuyomi_limine_repoint_default /mnt/boot/limine.conf
  else
    if [[ -f "$TSUKUYOMI_SHARE/boot/limine/limine.conf" ]]; then
      run install -m 0644 "$TSUKUYOMI_SHARE/boot/limine/limine.conf" /mnt/boot/limine.conf
    fi
    log "building initramfs via mkinitcpio -P"
    run arch-chroot /mnt mkinitcpio -P
  fi

  # Install Limine EFI binary + fallback path
  log "installing Limine EFI binaries & NVRAM boot entry"
  run mkdir -p /mnt/boot/EFI/limine /mnt/boot/EFI/BOOT
  run cp -f /mnt/usr/share/limine/BOOTX64.EFI /mnt/boot/EFI/limine/limine_x64.efi
  run cp -f /mnt/usr/share/limine/BOOTX64.EFI /mnt/boot/EFI/BOOT/BOOTX64.EFI

  if [[ -z ${TSUKUYOMI_DRYRUN:-} ]]; then
    local esp_disk esp_partnum
    esp_disk=$(lsblk -no pkname "$ESP_DEV" 2>/dev/null | head -n1 || true)
    esp_partnum=$(cat "/sys/class/block/$(basename "$ESP_DEV")/partition" 2>/dev/null || echo 1)
    if [[ -n $esp_disk ]]; then
      local existing_num
      while IFS= read -r existing_num; do
        [[ -n $existing_num ]] && efibootmgr -b "$existing_num" -B >/dev/null 2>&1 || true
      done < <(efibootmgr 2>/dev/null | sed -nE 's/^Boot([0-9A-Fa-f]{4})\*? Tsukuyomi OS\b.*/\1/p')
      efibootmgr --create --disk "/dev/$esp_disk" --part "$esp_partnum" \
        --label "Tsukuyomi OS" --loader '\EFI\limine\limine_x64.efi' --unicode || true
    fi
  else
    printf 'DRYRUN: efibootmgr --create --label "Tsukuyomi OS" --loader \\EFI\\limine\\limine_x64.efi\n'
  fi

  # Snapper configuration when @snapshots subvolume exists
  if [[ ${TSUKUYOMI_SUBVOL_SNAPSHOTS:-1} == 1 ]] && chroot_has snapper; then
    log "configuring Snapper for root snapshots + Limine menu integration"
    run arch-chroot /mnt umount /.snapshots || true
    run arch-chroot /mnt rmdir /.snapshots || true
    run arch-chroot /mnt snapper --no-dbus -c root create-config /
    run arch-chroot /mnt btrfs subvolume delete /.snapshots || true
    run arch-chroot /mnt mkdir -p /.snapshots
    run arch-chroot /mnt mount /.snapshots
    run arch-chroot /mnt chmod 750 /.snapshots
    if [[ -f /mnt/etc/limine-snapper-sync.conf ]]; then
      if grep -q '^EXCLUDE_SNAPSHOT_ENTRIES=' /mnt/etc/limine-snapper-sync.conf; then
        run sed -i 's|^EXCLUDE_SNAPSHOT_ENTRIES=.*|EXCLUDE_SNAPSHOT_ENTRIES="*fallback, Windows*, windows*"|' /mnt/etc/limine-snapper-sync.conf
      else
        run_sh 'printf "\nEXCLUDE_SNAPSHOT_ENTRIES=\"*fallback, Windows*, windows*\"\n" >> /mnt/etc/limine-snapper-sync.conf'
      fi
    fi
    chroot_has limine-snapper-sync && run arch-chroot /mnt systemctl enable limine-snapper-sync.service
    run arch-chroot /mnt systemctl enable snapper-cleanup.timer || true
    tsukuyomi_limine_repoint_default /mnt/boot/limine.conf
  fi
}

tsukuyomi_finalize() {
  log "unmounting target filesystems cleanly"
  run sync -f /mnt /mnt/boot
  tsukuyomi_cleanup_mounts || die "could not unmount or close the installed filesystems"
}
