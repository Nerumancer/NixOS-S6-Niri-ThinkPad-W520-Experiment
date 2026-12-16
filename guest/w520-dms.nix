# DMS + niri session bits for the ThinkPad W520.
# Imported by the live ISO (iso.nix) and copied to /etc/nixith on install.
{
  config,
  pkgs,
  lib,
  ...
}:
let
  dmsShell = pkgs.callPackage ./dms-shell.nix { };

  # NixithOS uses s6, not a systemd user manager. Upstream `niri-session`
  # waits on `systemctl --user start niri.service`, and its login-shell
  # re-exec loops with loginShellInit, so start niri directly with --session.
  w520NiriSession = pkgs.writeShellScriptBin "w520-niri-session" ''
    export XDG_CURRENT_DESKTOP=niri
    export XDG_SESSION_TYPE=wayland
    export PATH="/run/current-system/sw/bin:$PATH"
    exec ${lib.getExe pkgs.niri} --session
  '';
  niriSessionEntry = pkgs.writeTextDir "share/wayland-sessions/niri.desktop" ''
    [Desktop Entry]
    Name=Niri
    Comment=Niri with Dux Modular Shell
    Exec=/run/current-system/sw/bin/w520-niri-session
    Type=Application
    DesktopNames=niri
  '';
  niriSessionDesktop = pkgs.symlinkJoin {
    name = "w520-niri-session-desktop";
    paths = [
      w520NiriSession
      niriSessionEntry
    ];
    passthru.providedSessions = [ "niri" ];
  };
in
{
  # DMS itself, Quickshell (the QML runtime DMS drives), and the tools its
  # widgets and the niri config call.
  environment.systemPackages = [
    dmsShell
    w520NiriSession
    pkgs.quickshell
    pkgs.matugen
    pkgs.cava
    pkgs.khal
    pkgs.glib
    pkgs.networkmanager
    pkgs.alacritty
    pkgs.foot
    pkgs.fuzzel
    pkgs.xwayland-satellite
    pkgs.wl-clipboard
    pkgs.cliphist
    pkgs.libnotify
    pkgs.brightnessctl
    pkgs.playerctl
    pkgs.grim
    pkgs.slurp
    pkgs.pavucontrol
    pkgs.adwaita-icon-theme
    pkgs.hicolor-icon-theme
    pkgs.bibata-cursors
  ];

  # System-wide niri config. It starts DMS (`dms run`) and carries DMS's
  # niri layout and keybinds. A user file in ~/.config/niri/config.kdl takes
  # precedence; `dms setup` can deploy the per-user version of these files.
  environment.etc."niri/config.kdl".source = ./niri-config.kdl;

  # Display managers (ly/greetd) list this niri.desktop instead of the
  # upstream one, whose Exec=niri-session waits on systemd.
  services.displayManager.sessionPackages = lib.mkIf config.nixithos.desktop.niri.enable (
    lib.mkForce [ niriSessionDesktop ]
  );

  # With no display manager, logging in on tty1 starts niri directly. The
  # live ISO sets its own loginShellInit to do the same (and skip the
  # installer on tty1).
  environment.loginShellInit = lib.mkIf (
    config.nixithos.desktop.displayManager == "none"
    && config.nixithos.desktop.niri.enable
    && !(config.nixithos.liveInstaller or false)
  ) ''
    if [ "$(tty)" = /dev/tty1 ] && [ -z "''${WAYLAND_DISPLAY-}" ]; then
      exec ${w520NiriSession}/bin/w520-niri-session
    fi
  '';

  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
    XCURSOR_THEME = lib.mkDefault "Bibata-Modern-Ice";
    XCURSOR_SIZE = lib.mkDefault "24";
  };
  xdg.icons.fallbackCursorThemes = lib.mkDefault [ "Bibata-Modern-Ice" ];

  # Services that DMS talks to for network, Bluetooth, power, audio and
  # notifications. The niri module already enables polkit, rtkit, PipeWire
  # and elogind.
  networking.networkmanager.enable = lib.mkDefault true;
  hardware.bluetooth.enable = lib.mkDefault true;
  hardware.bluetooth.powerOnBoot = lib.mkDefault true;
  services.upower.enable = lib.mkDefault true;
  services.power-profiles-daemon.enable = lib.mkDefault true;
}
