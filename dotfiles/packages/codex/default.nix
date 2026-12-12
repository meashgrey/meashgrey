{ lib, pkgs, ... }:

# Codex CLI from the upstream prebuilt release.
#
# The Rust build is very slow (bundled V8, voice runtime), and the release
# ships a self-contained, statically linked package for each target. Use that
# instead of compiling from source. `codex-package-<target>.tar.gz` contains
# the CLI, the code-mode host, the exec server, ripgrep, bubblewrap and the
# voice runtime, all resolved relative to the package root.
let
  version = "0.177.3";
  target = "x86_64-unknown-linux-musl";

  release = pkgs.fetchurl {
    url = "https://github.com/openai/codex/releases/download/rust-v${version}/codex-package-${target}.tar.gz";
    hash = "sha256-OFrSO6blyD/s09uo4B8Dsao/htGD4IKKDnr4aZ8NuFA=";
  };
in
pkgs.stdenvNoCC.mkDerivation {
  pname = "codex";
  inherit version;

  src = release;

  nativeBuildInputs = [ pkgs.patchelf ];

  unpackPhase = ''
    runHook preUnpack
    mkdir -p codex-package
    tar -xzf $src -C codex-package
    runHook postUnpack
  '';

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/libexec
    cp -r codex-package $out/libexec/codex
    chmod -R u+w $out/libexec/codex

    # The CLI is statically linked; only the voice host is a glibc binary and
    # needs the NixOS loader and an rpath to the bundled runtime.
    voice=$out/libexec/codex/codex-resources/voice
    ${pkgs.patchelf}/bin/patchelf \
      --set-interpreter ${pkgs.glibc}/lib/ld-linux-x86-64.so.2 \
      --set-rpath "$voice/lib" \
      "$voice/bin/codex-voice-host" || true

    mkdir -p $out/bin
    ln -s $out/libexec/codex/bin/codex $out/bin/codex
    ln -s $out/libexec/codex/bin/codex-code-mode-host $out/bin/codex-code-mode-host
    ln -s $out/libexec/codex/bin/codex-exec-server $out/bin/codex-exec-server

    runHook postInstall
  '';

  meta = {
    description = "Lightweight coding agent that runs in your terminal";
    homepage = "https://github.com/openai/codex";
    license = lib.licenses.asl20;
    mainProgram = "codex";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
