{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  alsa-lib,
}:

stdenv.mkDerivation rec {
  pname = "pigma";
  version = "0.3.0";

  src = fetchurl {
    url = "https://github.com/akirco/pigma/releases/download/v${version}/pigma-x86_64-unknown-linux-gnu.tar.gz";
    hash = "sha256-14blHGh3RNZQCbwKgzekM3IMZ6dC24604kLTp+7eCT8=";
  };

  # The tarball contains a single bare binary named "pigma".
  nativeBuildInputs = [
    autoPatchelfHook
  ];

  # The gnu build links only against ALSA and the C++ runtime; the rest is static.
  buildInputs = [
    alsa-lib
    stdenv.cc.cc.lib
  ];

  unpackPhase = ''
    runHook preUnpack
    tar -xzf "$src"
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall
    install -Dm755 pigma "$out/bin/pigma"
    runHook postInstall
  '';

  meta = {
    description = "NetEase Cloud Music / local audio TUI client built with Ratatui";
    homepage = "https://github.com/akirco/pigma";
    license = lib.licenses.asl20;
    mainProgram = "pigma";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
