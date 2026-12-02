#!/usr/bin/env bash
# Pre-flight validation before touching any target disk.

tsukuyomi_preflight() {
  if [[ -z ${TSUKUYOMI_DRYRUN:-} ]]; then
    (( EUID == 0 )) || die "tsukuyomi-install must run as root"
    [[ -d /sys/firmware/efi ]] || die "UEFI firmware is required for Limine UKI installation"
  fi

  [[ -n ${TSUKUYOMI_DISK:-} ]] || die "TSUKUYOMI_DISK is required"
  if [[ -z ${TSUKUYOMI_DRYRUN:-} ]]; then
    TSUKUYOMI_DISK=$(realpath -- "$TSUKUYOMI_DISK") || die "cannot resolve disk path: %s" "$TSUKUYOMI_DISK"
    [[ -b $TSUKUYOMI_DISK ]] || die "target disk is not a block device: %s" "$TSUKUYOMI_DISK"
  fi

  [[ ${TSUKUYOMI_ESP_GIB:-2} =~ ^[1-9][0-9]*$ && ${TSUKUYOMI_ESP_GIB:-2} -le 32 ]] \
    || die "invalid TSUKUYOMI_ESP_GIB: %s" "${TSUKUYOMI_ESP_GIB:-}"

  [[ ${TSUKUYOMI_SWAP_GIB:-0} =~ ^[0-9]+$ && ${TSUKUYOMI_SWAP_GIB:-0} -le 128 ]] \
    || die "invalid TSUKUYOMI_SWAP_GIB: %s" "${TSUKUYOMI_SWAP_GIB:-}"

  [[ ${TSUKUYOMI_LOCALE:-} =~ ^[A-Za-z0-9_@.-]+$ ]] \
    || die "invalid locale: %s" "${TSUKUYOMI_LOCALE:-}"

  [[ ${TSUKUYOMI_KEYMAP:-} =~ ^[A-Za-z0-9_.-]+$ ]] \
    || die "invalid keymap: %s" "${TSUKUYOMI_KEYMAP:-}"

  [[ ${TSUKUYOMI_TIMEZONE:-} =~ ^[A-Za-z0-9_/+.-]+$ && ${TSUKUYOMI_TIMEZONE:-} != /* && ${TSUKUYOMI_TIMEZONE:-} != *..* ]] \
    || die "invalid timezone: %s" "${TSUKUYOMI_TIMEZONE:-}"

  case "${TSUKUYOMI_BROWSER:-none}" in
    ""|none|brave-bin|firefox|zen-browser-bin|chromium) ;;
    *) die "invalid browser selection: %s" "${TSUKUYOMI_BROWSER:-}" ;;
  esac

  [[ $TSUKUYOMI_HOSTNAME =~ ^[a-zA-Z0-9][a-zA-Z0-9-]{0,62}$ ]] \
    || die "invalid hostname: %s" "$TSUKUYOMI_HOSTNAME"

  [[ $TSUKUYOMI_USERNAME =~ ^[a-z_][a-z0-9_-]{0,31}$ ]] \
    || die "invalid username: %s" "$TSUKUYOMI_USERNAME"

  [[ ${TSUKUYOMI_FULLNAME:-} != *[:$'\r\n']* ]] \
    || die "invalid full name (contains ':' or newline)"

  [[ -n ${TSUKUYOMI_PASSWORD_HASH:-} ]] || die "TSUKUYOMI_PASSWORD_HASH is required"
  [[ $TSUKUYOMI_PASSWORD_HASH =~ ^\$[0-9a-zA-Z]+\$[^:$'\r\n']+$ ]] \
    || die "invalid TSUKUYOMI_PASSWORD_HASH format"

  if [[ ${TSUKUYOMI_ENCRYPT:-0} == 1 ]]; then
    [[ -n ${TSUKUYOMI_LUKS_PASSPHRASE:-} ]] \
      || die "TSUKUYOMI_LUKS_PASSPHRASE is required when encryption is enabled"
  fi

  [[ -d $TSUKUYOMI_SHARE ]] || die "Tsukuyomi data directory not found: %s" "$TSUKUYOMI_SHARE"

  log "preflight passed (disk=%s, user=%s, host=%s, encrypt=%s)" \
    "$TSUKUYOMI_DISK" "$TSUKUYOMI_USERNAME" "$TSUKUYOMI_HOSTNAME" "$TSUKUYOMI_ENCRYPT"
}
