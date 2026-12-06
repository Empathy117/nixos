{
  pkgs,
  lib,
  mkZipApp,
  mkDmgApp,
}:
let
  sublimeText = mkZipApp {
    pname = "sublime-text";
    version = "4200";
    url = "https://download.sublimetext.com/sublime_text_build_4200_mac.zip";
    hash = "sha256-SDXrKl0/KyI86TonFJ82DvFYr5+N1wi29QHXCMCB0xk=";
    appName = "Sublime Text.app";
    binLinks = [
      {
        name = "subl";
        path = "Contents/SharedSupport/bin/subl";
      }
    ];
  };

  clashVergeRev = mkDmgApp {
    pname = "clash-verge-rev";
    version = "2.4.4";
    url = "https://github.com/clash-verge-rev/clash-verge-rev/releases/download/v2.4.4/Clash.Verge_2.4.4_aarch64.dmg";
    hash = "sha256-F1h/SuVl+KQAf2mqkfFtkOVNjioG/xgHQhPJ/RdXIh8=";
    appName = "Clash Verge.app";
  };

  baiduNetdisk = mkDmgApp {
    pname = "baidunetdisk";
    version = "8.1.7";
    url = "https://pkg-ant.baidu.com/issue/netdisk/MACguanjia/8.1.7/BaiduNetdisk_mac_8.1.7_arm64.dmg";
    hash = "sha256-E8U2CVV0A5I2shPU/PbwZY+HLe8xf6o4fpGv1EBhCi0=";
    appName = "BaiduNetdisk_mac.app";
  };

  emacsJimeh = mkDmgApp {
    pname = "emacs-jimeh";
    version = "30.2-1";
    url = "https://github.com/jimeh/emacs-builds/releases/download/Emacs-30.2-1/Emacs.2025-08-14.636f166.emacs-30-2-1.macOS-11.arm64.dmg";
    hash = "sha256-gncCHtPrcWMzEgY4/8JWXBuJPpFG4Gc4uzUhYw856xk=";
    appName = "Emacs.app";
    binLinks = [
      {
        name = "emacs";
        path = "Contents/MacOS/Emacs";
      }
    ];
  };

  libreoffice = pkgs.libreoffice-bin.overrideAttrs (old: {
    postInstall = (old.postInstall or "") + ''
      cat > "$out/bin/soffice" <<EOF
      #!${pkgs.runtimeShell}
      exec "$out/Applications/LibreOffice.app/Contents/MacOS/soffice" "\$@"
      EOF
    '';
  });

  optionalOn = pkg: lib.optional (lib.meta.availableOn pkgs.stdenv.hostPlatform pkg) pkg;

  nixpkgsApps = lib.concatMap optionalOn [
    pkgs."ghostty-bin"
    pkgs.telegram-desktop
    pkgs.obsidian
    pkgs.raycast
    pkgs.iina
    pkgs.dbeaver-bin
    libreoffice
  ];

  customApps = [
    sublimeText
    clashVergeRev
    baiduNetdisk
    emacsJimeh
  ];
in
{
  nixpkgs = nixpkgsApps;
  custom = customApps;
  all = nixpkgsApps ++ customApps;
}
