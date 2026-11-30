# 月読 · Tsukuyomi OS

A custom Linux distribution built on **CachyOS (Arch Linux) + Hyprland + Ryoku**, featuring a **Limine (UKI + Snapper)** boot stack, **Plymouth** splash, **SDDM Wayland** kiosk greeter, **Bubble Tea v2** TUI installer, **Dynamic Notch**, and offline out-of-the-box **Windows (`WinBridge`)** and **Android (`DroidBridge`)** application compatibility.

![Tsukuyomi OS Desktop Preview](docs/screenshots/desktop-preview.jpg)

- **Desktop Shell & Patches Repository:** [alifconstantine/tsukuyomi-shell](https://github.com/alifconstantine/tsukuyomi-shell)
- **Official Landing Page Repository:** [alifconstantine/tsukuyomi-web](https://github.com/alifconstantine/tsukuyomi-web)
- **Source Releases & Release Notes:** [GitHub Releases](https://github.com/alifconstantine/tsukuyomi/releases) · [RELEASE_NOTES.md](RELEASE_NOTES.md)
- **Offline ISO Downloads (~5.7 GiB):** [SourceForge (`tsukuyomi-os`)](https://sourceforge.net/projects/tsukuyomi-os/files/latest/download)

---

## Showcase

| Dynamic Notch & QS Bar | Tsukuyomi Store & Subshells |
| :---: | :---: |
| ![Dynamic Notch](docs/screenshots/desktop-notch.webp) | ![Tsukuyomi Store](docs/screenshots/store-subshells.webp) |
| **Tsukuyomi Wallpapers (`ryogami`)** | **Kitty + `tsukuyomi-fetch`** |
| ![Wallpapers](docs/screenshots/wallpapers.webp) | ![Fastfetch](docs/screenshots/fastfetch.webp) |
| **Bubble Tea v2 TUI Installer** | **SDDM Wayland (`Clockwork Orbital`)** |
| ![TUI Installer](docs/screenshots/tui-installer.webp) | ![SDDM Orbital](docs/screenshots/sddm-orbital.webp) |

---

## Highlights

- **Modern UEFI Boot Stack:** `Limine` Unified Kernel Images (UKI) with bootable **Snapper Btrfs** snapshots (`btrfs-overlayfs`), `Plymouth` (`tsukuyomi` hybrid splash), `SDDM` Wayland `weston` kiosk greeter (`clockwork/orbital` theme), and `tsukuyomi-lock` (`WlSessionLock` + PAM).
- **Interactive TUI Installer:** Go **Bubble Tea v2** installer (`cage` + `foot` live session) with guided GPT partitioning (`2 GiB ESP` + Btrfs subvolumes `@`, `@home`, `@swap`), optional **LUKS2** full-disk encryption, browser picker, and **Flatpak + Flathub** integration.
- **Tsukuyomi Desktop:** Neutral Dark/Light **Hyprland + Ryoku** environment with 3-pill **QS Bar Islands**, 13-tab **Dynamic Notch**, **Tsukuyomi Hub**, **Tsukuyomi Store**, **Tsukuyomi Wallpapers** (`ryogami`), **Tsukuyomi Monitor** (`ryomanager`), and automatic `TSUKUYOMI_SOFTWARE_RENDERER=1` fallback for VMs.
- **Offline Windows & Android Compatibility:**
  - **WinBridge (`.exe` / `.msi` / `.lnk`):** Offline `wine-staging` + `ntsync` + `dxvk-mingw-git` + `vkd3d-proton-mingw-git` + `umu-launcher`, isolated per-app prefixes, **Bubblewrap (`bwrap`)** sandboxing, native GUI `WinInstaller`, and prefix `Force Stop`.
  - **DroidBridge (`.apk` / `.xapk` / `.apkm`):** Offline **Waydroid** (LineageOS 20) with pre-seeded SHA-256 verified **F-Droid** & **Aurora Store**, Phone viewport presets (`Compact`/`Standard`/`Wide`, `Super+Alt+R`), **Gamescope** 16:9 Game Mode, 10-minute auto-idle RAM sleep, and native GUI `DroidInstaller`.

---

## System Requirements

### Target Machine (Installation & Daily Use)

| Component | Minimum | Recommended | Notes |
| :--- | :--- | :--- | :--- |
| **CPU Architecture** | x86-64 (64-bit), 2 cores | x86-64-v3 (Intel Haswell 2013+ / AMD Excavator 2015+), 4+ cores | CachyOS `cachyos-v3` optimizations target x86-64-v3; standard x86-64 CPUs remain supported. |
| **Firmware** | **64-bit UEFI** (required) | 64-bit UEFI with **Secure Boot: Disabled** | Limine UKI + `efibootmgr` requires UEFI firmware. Legacy BIOS installations are blocked by pre-flight checks. |
| **Memory (RAM)** | 4 GiB | 8 GiB – 16 GiB+ | 4 GiB is sufficient for the live installer and basic desktop; 8 GiB+ is recommended when running WinBridge or DroidBridge (Waydroid). |
| **Storage** | 32 GiB free disk | 64 GiB+ SSD / NVMe | Guided partitioning creates a `2 GiB` FAT32 ESP + Btrfs root + default `4 GiB` swapfile. Extra space is recommended for Btrfs snapshots and Windows/Android apps. |
| **Graphics (GPU)** | OpenGL / Vulkan GPU or VM (`virtio-vga-gl` / `llvmpipe`) | AMD Radeon, Intel Graphics, or NVIDIA Turing+ (GTX 16xx / RTX 20xx+) | NVIDIA uses `linux-cachyos-nvidia-open` (Turing / RTX 20-series and newer). Software-rendered VMs automatically enable the lightweight `TSUKUYOMI_SOFTWARE_RENDERER=1` profile. |
| **Installation Media** | USB Flash Drive ≥ 8 GB | USB 3.0 ≥ 8 GB | The full offline ISO is ~5.7 GiB. Flash using Ventoy, `dd`, Rufus (DD mode), or BalenaEtcher. |
| **Network** | Not required (Offline ISO) | Ethernet or Wi-Fi post-install | Full offline ISO installs without internet. Internet is required post-install for system updates, Flatpak/Flathub, Store add-ons, and online Notch widgets. |

### Build Host (Building the ISO from Source)

| Component | Requirement |
| :--- | :--- |
| **Host OS** | Arch Linux or CachyOS (`x86_64`) |
| **Memory (RAM)** | ≥ 8 GiB (≥ 24 GiB if using `-r` RAM build mode) |
| **Free Disk Space** | ≥ 35–40 GiB (for `build/` workdir, offline repo, source cache, and output ISO) |
| **Packages** | `archiso`, `base-devel`, `fakeroot`, `git`, `go`, `jq`, `curl`, `libarchive` (`bsdtar`), `nodejs`, `npm`, `pkgconf`, `gtk3`, `webkit2gtk-4.1`, Arch & CachyOS keyrings; optional `qemu-desktop` + `edk2-ovmf` for `./testiso.sh` |

---

## Download & Installation

1. Download the full offline `.iso` (~5.7 GiB) from [SourceForge (`tsukuyomi-os`)](https://sourceforge.net/projects/tsukuyomi-os/files/v1.0.0/tsukuyomi-os-v1.0.0-x86_64.iso/download) and grab the `.sha256` checksum from SourceForge or [GitHub Releases](https://github.com/alifconstantine/tsukuyomi/releases).
2. Verify the downloaded ISO checksum:
   ```bash
   sha256sum -c tsukuyomi-*.iso.sha256
   ```
3. Write the `.iso` to an 8 GB+ USB drive (using Ventoy, Rufus in DD mode, BalenaEtcher, or `dd`).
4. Disable **Secure Boot** in firmware settings, boot in **UEFI mode**, and follow the on-screen **Tsukuyomi TUI Installer**.

---

## Build from Source

Build from the full `tsukuyomi-os` workspace alongside the sibling `tsukuyomi-shell/` and `scripts/` directories on an Arch/CachyOS host.

Place the pinned upstream Ryoku archives listed in [packages/ryoku-input.sha256](packages/ryoku-input.sha256) (including `ryoku-cursors`) in `/var/cache/pacman/pkg` or set `TSUKUYOMI_RYOKU_CACHE` to their directory.

### Offline ISO (recommended)

```bash
./buildiso.sh
```

The build pipeline automatically:
1. Fetches and SHA-256 verifies pre-seeded Android store APKs (`F-Droid.apk`, `AuroraStore.apk`) via `installer/fetch-compat-apks.sh` ([packages/compat-apks.sha256](packages/compat-apks.sha256)).
2. Verifies pinned Ryoku archives and builds the local desktop repo (`tsukuyomi-ryoku-desktop`, `ryoku-shell`, `ryogami`, `ryomanager`, `ryoku-cursors`, Store helpers) via `installer/build-ryoku-repo.sh`. Source archives and Go/npm caches are stored in `repo/ryoku/source-cache/` (override with `TSUKUYOMI_SOURCE_CACHE`).
3. Builds and validates all 150 hardware × browser × Flatpak combinations for the embedded offline CachyOS/Arch repository (`installer/build-offline-repo.sh`), including offline Windows (`wine-staging`, `wine-mono`, `wine-gecko`, `dxvk-mingw-git`, `vkd3d-proton-mingw-git`, `umu-launcher`, `bubblewrap`) and Android (`waydroid`, `waydroid-image`, `android-tools`, `gamescope`) runtimes.
4. Syncs assets and builds the `tsukuyomi-tui` binary via `../scripts/sync-to-iso.sh`, then runs `mkarchiso`.

### Online ISO (smaller image)

Bundles the Tsukuyomi desktop repository and fetches base system packages from mirrors during installation:

```bash
./buildiso.sh -n
```

Output ISO and `.sha256` checksum are written to `out/tsukuyomi/`.

---

## Test in QEMU (UEFI)

```bash
./testiso.sh
```

Boots the latest built ISO in UEFI QEMU (`edk2-ovmf`) with a disposable `32G` virtual disk (`4096 MiB` RAM, `4` vCPUs). Override defaults with `TSUKUYOMI_VM_ISO`, `TSUKUYOMI_VM_RAM`, `TSUKUYOMI_VM_CPUS`, or `TSUKUYOMI_VM_DISK`.

## Verification

```bash
cd installer/tui && go test -v ./...
python3 -m unittest discover -s system/compat/tests -v
```

## License

Licensed under [GNU General Public License v3.0](LICENSE).
