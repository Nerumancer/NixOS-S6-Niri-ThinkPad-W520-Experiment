# NixOS (on s6) + niri + DMS for the ThinkPad W520

A live/installation ISO for the ThinkPad W520:

- **Base:** [NixithOS](https://github.com/YoungEscapist/nixithos) 26.11 (pinned `dd3cfcafd316` nixpkgs).
  NixOS modules and packages, with **s6** (`s6-linux-init` + `s6-rc`) as PID 1 and
  service manager instead of systemd. This is not stock NixOS.
- **Desktop:** [niri](https://github.com/niri-wm/niri) 26.04 (Wayland, scrollable tiling)
  with [DMS (Dux Modular Shell)](https://github.com/duxlabs-dev/dux-shell) 2.1.2 on top.
- **Installer:** NixithOS's console (TUI) installer, with the generated configuration
  patched to include DMS and the niri configuration.

## Build the ISO

On a machine with Nix and flakes:

```sh
nix build .#iso
ls -lh result/
```

The ISO appears as `result/nixithos-26.11-x86_64-linux.iso`.

The GitHub Actions workflow `.github/workflows/build-iso.yml` builds the same ISO on a
GitHub runner and uploads it as the `nixithos-w520-niri-dms-iso` artifact. This keeps
the build off a low-space local machine.

Do not commit the ISO file to the repository.

## Boot the live ISO

Copy the ISO to a Ventoy USB (or write it directly with `dd`) and boot the W520.

- tty1 logs in as `nixith` (empty password) and starts `w520-niri-session`
  (`niri --session`). Upstream `niri-session` is not used because it waits on
  `systemctl --user`, which does not work on s6.
  niri reads `/etc/niri/config.kdl` (from `guest/niri-config.kdl`), which starts DMS
  with `spawn-at-startup "/run/current-system/sw/bin/dms" "run"`.
- The live session uses no display manager. To reach a console, switch to tty2
  (`Ctrl+Alt+F2`), log in as `nixith` (empty password), and run:

  ```sh
  sudo nixith-installer
  ```

  The same installer is also on the live image (`niri` option in the Desktop step).

The installer is a text UI, not a graphical one. NixithOS does not ship Calamares or
another graphical installer on s6.

## Install to disk

In the installer:

- Pick **niri** as the desktop, and a login manager (ly or greetd/tuigreet) or console.
- Pick s6 (the default init).
- On the W520, UEFI with systemd-boot, Limine or GRUB works; BIOS installs GRUB.
- The generated configuration imports `./w520-dms.nix`; the installer copies
  `w520-dms.nix`, `dms-shell.nix` and `niri-config.kdl` into `/etc/nixith/`.
- After installation, `nixithos.desktop.niri.enable = true` plus `w520-dms.nix`
  provides niri, DMS, Quickshell, the niri/DMS configuration and the services DMS
  uses; it also provides the niri session entry (`w520-niri-session`) for ly/greetd
  and console autostart when no display manager is used
  (NetworkManager, BlueZ, UPower, power-profiles-daemon, PipeWire, polkit, elogind).

## Hardware notes (W520)

- The Quadro 1000M is a Fermi GPU. Its newest Nvidia driver is the legacy 390 series,
  which is not a good fit for Wayland/niri. Use the Intel integrated graphics with
  Mesa for the niri session; the NVIDIA GPU is better left alone for the desktop.
- 24 GB RAM and the i7-2760QM are more than enough for niri and DMS.
- niri does not render with QEMU's software EGL, so a QEMU boot test shows the system
  booting and s6 running but not a visible desktop.

## Configure niri / DMS as a user

The system config is `/etc/niri/config.kdl`. For a personal config, copy the DMS
defaults or create `~/.config/niri/config.kdl`. DMS can deploy its per-user files:

```sh
dms setup
```

A user config in `~/.config/niri/config.kdl` overrides `/etc/niri/config.kdl`.

## Layout

| Path | Purpose |
|---|---|
| `flake.nix` | Inputs: nixpkgs pin, NixithOS pin; exposes `packages.x86_64-linux.iso`. |
| `iso.nix` | NixithOS live ISO + niri + live autologin + patched installer overlay. |
| `guest/w520-dms.nix` | DMS package, dependencies, services, `/etc/niri/config.kdl`. |
| `guest/dms-shell.nix` | DMS 2.1.2 packaged from source against the system nixpkgs. |
| `guest/niri-config.kdl` | DMS niri config: autostart, layout, colors, keybinds. |
| `installer/install.sh` | NixithOS installer, patched to copy/import the guest files. |
| `.github/workflows/build-iso.yml` | Remote ISO build on GitHub Actions. |

## Limitations / status

- NixithOS is a young, experimental project; the W520 build has not been tested on real
  W520 hardware here.
- DMS is built from source by this flake (it is not in the pinned nixpkgs).
- NixithOS does not implement every systemd feature; see NixithOS's own
  `docs/status.md` (for example `networking.useNetworkd` is not available).
- The graphical installer is not available; the installer is the NixithOS TUI.
- The NVIDIA legacy driver is not installed by this ISO.
