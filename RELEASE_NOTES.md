# 月読 · Tsukuyomi OS v1.0.0 Release Notes

First stable public release of **Tsukuyomi OS** — a custom Linux distribution built on **CachyOS (Arch Linux)** and **Hyprland (Wayland)**, featuring a modern **Limine (UKI + Snapper Btrfs)** boot stack, interactive **Bubble Tea v2** TUI installer, **13-tab Dynamic Notch**, **Tsukuyomi Store**, and offline out-of-the-box **Windows (`WinBridge`)** and **Android (`DroidBridge`)** application compatibility.

---

## Download Offline ISO

| Asset | Location | Details |
| :--- | :--- | :--- |
| **Offline ISO (Recommended)** | [Download from SourceForge](https://sourceforge.net/projects/tsukuyomi-os/files/v1.0.0/tsukuyomi-os-v1.0.0-x86_64.iso/download) | `tsukuyomi-os-v1.0.0-x86_64.iso` · **5.7 GiB** (`6,031,548,416` bytes) · Installs 100% offline |
| **SourceForge Release Folder** | [sourceforge.net/projects/tsukuyomi-os/files/v1.0.0](https://sourceforge.net/projects/tsukuyomi-os/files/v1.0.0/) | Direct ISO, `.sha256`, and `.pkgs.txt` |
| **Checksums & Package Manifest** | [GitHub Release v1.0.0](https://github.com/alifconstantine/tsukuyomi/releases/tag/v1.0.0) | `tsukuyomi-os-v1.0.0-x86_64.iso.sha256` & `.pkgs.txt` (299 live packages) |

### Verify SHA-256 Checksum

```text
6e7ffdd9b534f33eab2fe00bd709d561b2009b675fd4b8a3ad97f53f3e05ff61  tsukuyomi-os-v1.0.0-x86_64.iso
```

```bash
sha256sum -c tsukuyomi-os-v1.0.0-x86_64.iso.sha256
```

---

## What's Included in v1.0.0

### 1. Boot Stack & Offline TUI Installer
- **Limine UEFI Bootloader (UKI):** Unified Kernel Images on `Linux 7.3.5-2-cachyos` with automatic bootable **Snapper Btrfs** snapshots (`btrfs-overlayfs`).
- **Plymouth Hybrid Splash (`tsukuyomi`):** Pure black `#000000` framebuffer splash with vector `月読 | TSUKUYOMI` logo, live systemd readout, and LUKS2 passphrase prompt.
- **Bubble Tea v2 Guided TUI Installer:** Runs inside a lightweight Wayland kiosk (`cage` + `foot`), validating 64-bit UEFI, creating GPT `2 GiB` FAT32 ESP + Btrfs (`@`, `@home`, `@swap`) + default `4 GiB` swapfile, optional **LUKS2** full-disk encryption, browser picker, and **Flatpak + Flathub** registration across **150 validated offline combinations**.
- **SDDM Wayland & Session Lockscreen:** `weston` kiosk greeter guarded by `tsukuyomi-greeter-guard.service` with **Clockwork Orbital** theme (`Bibata-Modern-Classic` cursors) and matching `tsukuyomi-lock` (`WlSessionLock` + PAM).

### 2. Tsukuyomi Desktop (`tsukuyomi-shell` v1.0.0 · Ryoku `08ff328`)
- **QS Bar Islands & 13-Tab Dynamic Notch:** Three-pill frosted top bar whose centered Dynamic Notch expands lazily across `Home`, `Music`, `Calendar`, `To-Do`, `Timer`, `Notifications`, `Clipboard`, `Files` (Shelf + `rclone` Google Drive), `Translate`, `Teleprompter`, `Weather`, `Health`, and `System` + Hub-styled Notch Settings.
- **Tsukuyomi Hub & Store:** Unified control center (`General`, `Theme & Accent`, `Bar Studio`, `Dock` + Stage Editor, `Lockscreen`, `Compatibility`, `Add-ons`, `Subshells`) and Store featuring **5 Subshells** (`Caelestia`, `Gokko`, `Imi`, `Python`, `Tansu`), **19 Bar Styles**, Flatpak/Flathub Apps, Bundles, and **Compat Add-ons** (`winboat`, `faugus-launcher`, `proton-cachyos-native`).
- **Tsukuyomi Wallpapers (`ryogami`) & Monitor (`ryomanager`):** `Super+W` slanted carousel with **26 offline wallpapers** (`Cloud Valley` default) and colour filter; hardened Monitor (`Processes`, `Performance`, `System`) safe on Wayland, NVIDIA, and `llvmpipe`.
- **Terminal & Shell:** `kitty 0.51.1` + `foot` with `fish 4.9.3`, Starship prompt, and `tsukuyomi-fetch` (Kitty graphics emblem + crescent ASCII fallback).
- **VM & CPU Rendering Safety:** Automatic `TSUKUYOMI_SOFTWARE_RENDERER=1` detection disables heavy FBO blurs and transitions from frame 1 under `llvmpipe`.

### 3. Offline Windows & Android Compatibility
- **WinBridge (`.exe` / `.msi` / `.lnk`):** Offline `wine-staging` + `ntsync` + `dxvk-mingw-git` + `vkd3d-proton-mingw-git` + `umu-launcher`, isolated per-app prefixes, hardened **Bubblewrap (`bwrap`)** sandbox (`--cap-drop ALL`, `--unshare-uts`, no D-Bus session bus exposure), ClearType & DPI sync, local `file://` URI read-only `E:\` mapping, native `WinInstaller` wizard, `/win` launcher filter, and Hub `Force Stop`.
- **DroidBridge (`.apk` / `.xapk` / `.apkm`):** Offline **Waydroid** (LineageOS 20) with SHA-256 verified **F-Droid** & **Aurora Store** pre-seeded, resizable Phone viewports (`Compact` / `Standard` / `Wide` via `Super+Alt+R`), **Gamescope** (`--expose-wayland`) 16:9 Game Mode, 10-minute auto-idle RAM sleep (`OOMScoreAdjust=500`), native `DroidInstaller` wizard, `/apk` launcher filter, and automatic desktop icon export (`tsukuyomi-droid-watch.service`).

---

## System Requirements

| Component | Minimum | Recommended |
| :--- | :--- | :--- |
| **CPU Architecture** | x86-64 (64-bit), 2 cores | x86-64-v3 (Intel Haswell 2013+ / AMD Excavator 2015+), 4+ cores |
| **Firmware** | **64-bit UEFI** (required) | 64-bit UEFI, **Secure Boot: Disabled** |
| **Memory (RAM)** | 4 GiB | 8 GiB – 16 GiB+ |
| **Storage** | 32 GiB free disk | 64 GiB+ SSD / NVMe |
| **Graphics (GPU)** | OpenGL / Vulkan GPU or VM (`virtio-vga-gl` / `llvmpipe`) | AMD Radeon, Intel Graphics, or NVIDIA Turing+ (GTX 16xx / RTX 20xx+ via `nvidia-open`) |
| **USB Media** | ≥ 8 GB USB flash drive | USB 3.0 ≥ 8 GB (Ventoy, `dd`, Rufus DD mode, or BalenaEtcher) |
| **Network** | Not required (Offline ISO) | Ethernet / Wi-Fi post-install |

---

## Verified Build & Package Stack
- **Kernel:** `Linux 7.3.5-2-cachyos`
- **Compositor & Terminal:** `Hyprland 0.57.2 (Wayland)` · `fish 4.9.3` · `kitty 0.51.1`
- **Desktop Packages:** `tsukuyomi-ryoku-desktop 1.0.9.r6109.g08ff328-42` · `ryoku-shell` (pkgrel 3) · `ryogami` (pkgrel 4) · `ryomanager` (pkgrel 3)
- **Automated Verification:** Go TUI tests & 38 WinBridge/DroidBridge Python unit tests passing · 150 offline package combinations validated
- **Repositories:** [alifconstantine/tsukuyomi](https://github.com/alifconstantine/tsukuyomi) · [alifconstantine/tsukuyomi-shell](https://github.com/alifconstantine/tsukuyomi-shell) · [alifconstantine/tsukuyomi-web](https://github.com/alifconstantine/tsukuyomi-web)
