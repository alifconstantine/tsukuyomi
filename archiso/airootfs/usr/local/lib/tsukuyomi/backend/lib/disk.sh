#!/usr/bin/env bash
# Guided whole-disk GPT layout: 2 GiB EFI System Partition + Btrfs root/LUKS partition.

tsukuyomi_partition_whole() {
  local esp_mib=$(( ${TSUKUYOMI_ESP_GIB:-2} * 1024 ))
  local esp_end_mib=$(( 1 + esp_mib ))

  log "wiping & creating GPT table on %s (ESP=%s MiB)" "$TSUKUYOMI_DISK" "$esp_mib"
  if [[ -z ${TSUKUYOMI_DRYRUN:-} ]]; then
    # Release any pre-existing mounts, swaps, or LVM volumes on the target disk.
    local child
    while IFS= read -r child; do
      [[ -n $child ]] || continue
      swapoff "$child" 2>/dev/null || true
      umount -R "$child" 2>/dev/null || true
    done < <(lsblk -nrpo NAME "$TSUKUYOMI_DISK" 2>/dev/null | tac)
    command -v vgchange >/dev/null 2>&1 && vgchange -an >/dev/null 2>&1 || true
  fi
  run wipefs -af "$TSUKUYOMI_DISK"
  run sgdisk --zap-all "$TSUKUYOMI_DISK"
  run parted -s "$TSUKUYOMI_DISK" mklabel gpt
  run parted -s "$TSUKUYOMI_DISK" mkpart "ESP" fat32 1MiB "${esp_end_mib}MiB"
  run parted -s "$TSUKUYOMI_DISK" set 1 esp on
  run parted -s "$TSUKUYOMI_DISK" mkpart "TSUKUYOMI" "${esp_end_mib}MiB" 100%

  run partprobe "$TSUKUYOMI_DISK"
  run udevadm settle

  ESP_DEV=$(part_dev "$TSUKUYOMI_DISK" 1)
  ROOT_PART=$(part_dev "$TSUKUYOMI_DISK" 2)
  if [[ -z ${TSUKUYOMI_DRYRUN:-} ]]; then
    local tries=0
    while (( tries < 20 )); do
      [[ -b $ESP_DEV && -b $ROOT_PART ]] && break
      tries=$((tries + 1))
      sleep 0.25
    done
    [[ -b $ESP_DEV && -b $ROOT_PART ]] || die "partition device nodes did not appear: %s %s" "$ESP_DEV" "$ROOT_PART"
  fi
  export ESP_DEV ROOT_PART
  log "partitions ready: ESP=%s ROOT=%s" "$ESP_DEV" "$ROOT_PART"
}
