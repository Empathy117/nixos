{
  lib,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
  stdenv,
}:
let
  version = "1.9.0";

  sources = {
    aarch64-darwin = {
      file = "pi-darwin-arm64.tar.gz";
      hash = "sha256-RPfhLFarLkRAFN/BrFNWvgdPA11YHaKzCFFCFqotOLk=";
    };
    x86_64-darwin = {
      file = "pi-darwin-x64.tar.gz";
      hash = "sha256-4Zy4xuBdcnivBZ1xUCc1WWK4hr6p1Wtfgop32N96BLU=";
    };
    x86_64-linux = {
      file = "pi-linux-x64.tar.gz";
      hash = "sha256-/QImvwwdEd4z15FdYfq8BvBsBUnppfLU2TZjagKT6EI=";
    };
    aarch64-linux = {
      file = "pi-linux-arm64.tar.gz";
      hash = "sha256-42COgo2s368OAvX+zhAs5xoRZZAn8sjJAoGGhN4eJ60=";
    };
  };

  inherit (stdenvNoCC.hostPlatform) system;
  source = sources.${system} or (throw "pi-coding-agent: unsupported system ${system}");
in
stdenvNoCC.mkDerivation {
  pname = "pi-coding-agent";
  inherit version;

  src = fetchurl {
    url = "https://github.com/earendil-works/pi/releases/download/v${version}/${source.file}";
    inherit (source) hash;
  };

  sourceRoot = "pi";

  nativeBuildInputs = lib.optionals stdenvNoCC.hostPlatform.isLinux [ autoPatchelfHook ];
  buildInputs = lib.optionals stdenvNoCC.hostPlatform.isLinux [ stdenv.cc.cc.lib ];

  # Prebuilt bundle: the `pi` executable resolves its assets (theme/, native/,
  # node_modules/, wasm) relative to the directory it lives in, so keep the
  # release tree intact and only link the entrypoint into $out/bin.
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/share/pi" "$out/bin"
    cp -r . "$out/share/pi"
    chmod +x "$out/share/pi/pi"
    ln -s "$out/share/pi/pi" "$out/bin/pi"

    runHook postInstall
  '';

  meta = {
    description = "Self-extensible interactive coding agent CLI";
    homepage = "https://pi.dev";
    changelog = "https://github.com/earendil-works/pi/releases/tag/v${version}";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    mainProgram = "pi";
    platforms = lib.attrNames sources;
  };
}
