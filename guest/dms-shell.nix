# Dux Modular Shell (DMS) 2.1.2, packaged from source against the system's
# nixpkgs (so its library paths match NixithOS's systemd-free replacements).
# Adapted from the upstream flake (github.com/duxlabs-dev/dux-shell).
{
  lib,
  buildGoModule,
  fetchFromGitHub,
  makeWrapper,
  fprintd,
  pam,
  pam_u2f,
  qt6,
  kdePackages,
}:
let
  version = "2.1.2+date=2026-11-08_43255a4";

  root = fetchFromGitHub {
    owner = "duxlabs-dev";
    repo = "dux-shell";
    rev = "43255a46ea01e9d0de1fe8ce9897c0d71566b2a8";
    hash = "sha256-D8Ps69xp345EKBDqgznn5kDeb2UEOtNX5+wChMKGBDo=";
  };

  qmlCommon = fetchFromGitHub {
    owner = "duxlabs-dev";
    repo = "dux-qml-common";
    rev = "0877466a25b8e191a865bf75d0e500de6351ae04";
    hash = "sha256-04v9TZkFikV738/IQCqDqGj+ejT8R6/uwrsatDVlHdo=";
  };

  qtPackages = with kdePackages; [
    kirigami.unwrapped
    sonnet
    qtmultimedia
    qtimageformats
    kimageformats
  ];

  qmlImportPath = lib.concatStringsSep ":" (
    map (o: "${o}/${qt6.qtbase.qtQmlPrefix}") qtPackages
  );
  qtPluginPath = lib.concatStringsSep ":" (
    map (o: "${o}/${qt6.qtbase.qtPluginPrefix}") qtPackages
  );
in
buildGoModule {
  pname = "dms-shell";
  inherit version;

  src = root;
  modRoot = "core";

  vendorHash = "sha256-VP9hmrJwlnjISkLGPjn5Qd7DTbnZrv0KqlgclzXE1Bw=";
  subPackages = [ "cmd/dms" ];
  ldflags = [
    "-s"
    "-w"
    "-X 'main.Version=${version}'"
  ];

  nativeBuildInputs = [ makeWrapper ];

  postInstall = ''
    mkdir -p $out/share/quickshell/dms
    tar -C ${root}/quickshell --mode=u+w --exclude-from=${root}/scripts/shell-test-excludes.txt -cf - . \
      | tar -C $out/share/quickshell/dms -xf -

    rm -f $out/share/quickshell/dms/DCommon
    tar -C ${qmlCommon} --mode=u+w --exclude-from=${root}/scripts/shell-test-excludes.txt -cf - DCommon \
      | tar -C $out/share/quickshell/dms -xf -

    echo "${version}" > $out/share/quickshell/dms/VERSION

    install -Dm644 ${root}/assets/dms-open.desktop \
      $out/share/applications/dms-open.desktop
    install -Dm644 ${root}/assets/dev.duxlabs.shell.desktop \
      $out/share/applications/dev.duxlabs.shell.desktop
    install -Dm644 ${root}/assets/dev.duxlabs.shell.notepad.desktop \
      $out/share/applications/dev.duxlabs.shell.notepad.desktop
    install -Dm644 ${root}/assets/dev.duxlabs.shell.svg \
      $out/share/icons/hicolor/scalable/apps/dev.duxlabs.shell.svg

    wrapProgram $out/bin/dms \
      --add-flags "-c $out/share/quickshell/dms" \
      --run 'export DMS_ORIG_NIXPKGS_QT6_QML_IMPORT_PATH="''${NIXPKGS_QT6_QML_IMPORT_PATH:-}"' \
      --run 'export DMS_ORIG_QT_PLUGIN_PATH="''${QT_PLUGIN_PATH:-}"' \
      --prefix "NIXPKGS_QT6_QML_IMPORT_PATH" ":" "${qmlImportPath}" \
      --prefix "QT_PLUGIN_PATH" ":" "${qtPluginPath}"

    # Absolute PAM module paths, as in the upstream package.
    substituteInPlace $out/share/quickshell/dms/assets/pam/fprint \
      --replace-fail pam_fprintd.so ${fprintd}/lib/security/pam_fprintd.so \
      --replace-fail pam_deny.so ${pam}/lib/security/pam_deny.so \
      --replace-fail pam_permit.so ${pam}/lib/security/pam_permit.so
    substituteInPlace $out/share/quickshell/dms/assets/pam/u2f \
      --replace-fail pam_u2f.so ${pam_u2f}/lib/security/pam_u2f.so \
      --replace-fail pam_deny.so ${pam}/lib/security/pam_deny.so \
      --replace-fail pam_permit.so ${pam}/lib/security/pam_permit.so
    substituteInPlace $out/share/quickshell/dms/assets/pam/other \
      --replace-fail pam_deny.so ${pam}/lib/security/pam_deny.so
  '';

  meta = {
    description = "Dux Modular Shell (DMS), a desktop shell for Wayland compositors";
    homepage = "https://duxlabs.dev";
    license = lib.licenses.mit;
    mainProgram = "dms";
    platforms = lib.platforms.linux;
  };
}
