# Live/installation ISO for the ThinkPad W520.
# Base: NixithOS (NixOS modules on s6-rc), booting niri + DMS.
{
  config,
  lib,
  pkgs,
  nixithosSrc,
  ...
}:
let
  w520DmsGuestDir = ./guest;
in
{
  imports = [
    "${nixithosSrc}/images/iso.nix"
    ./guest/w520-dms.nix
  ];

  nixpkgs.hostPlatform = "x86_64-linux";

  # Desktop: niri + DMS on s6. For the live session the console auto-logs in
  # as "nixith" and starts niri on tty1. The installer stays available on
  # tty2: log in as nixith (empty password) and run `sudo nixith-installer`.
  nixithos.desktop.niri.enable = true;
  nixithos.desktop.displayManager = "none";

  # w520-niri-session (from guest/w520-dms.nix) runs `niri --session`; the
  # upstream niri-session waits on systemctl --user, which does not work on s6.
  environment.loginShellInit = lib.mkForce ''
    if [ "$(tty)" = /dev/tty1 ] && [ -z "''${WAYLAND_DISPLAY-}" ]; then
      exec /run/current-system/sw/bin/w520-niri-session
    fi
  '';

  # The NixithOS installer, patched so that an installed system also gets DMS
  # and the niri configuration (the guest/ files are copied to /etc/nixith).
  nixpkgs.overlays = [
    (
      final: prev: {
        nixithos = prev.nixithos.overrideScope (
          self: super: {
            installer = super.installer.overrideAttrs (old: {
              postInstall = (old.postInstall or "") + ''
                install -Dm755 ${./installer/install.sh} "$out/libexec/nixith-installer/install.sh"
                patchShebangs "$out/libexec/nixith-installer/install.sh"
                substituteInPlace "$out/libexec/nixith-installer/install.sh" \
                  --replace-fail '@W520_DMS_DIR@' '${w520DmsGuestDir}'
              '';
            });
          }
        );
      }
    )
  ];

  system.stateVersion = "26.11";
}
