{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
}:

stdenv.mkDerivation rec {
  pname = "tuillem";
  version = "0.1.4";

  # Upstream ships a static-ish binary that only links against glibc; the
  # tarball contains a single `tuillem` executable at its root.
  src = fetchurl {
    url = "https://github.com/seesee/tuillem/releases/download/v${version}/tuillem-x86_64-unknown-linux-gnu.tar.gz";
    hash = "sha256-uPYMvNl2/5Qa0VEqLgip3dalARaj8AlawB3sXKQ+efQ=";
  };

  nativeBuildInputs = [ autoPatchelfHook ];

  # The binary needs libgcc_s (dlopened by the Rust runtime) at patch time.
  buildInputs = [ stdenv.cc.cc.lib ];

  dontConfigure = true;
  dontBuild = true;

  # The tarball has no top-level directory, so unpack it by hand.
  unpackPhase = ''
    runHook preUnpack
    tar xzf $src
    runHook postUnpack
  '';
  sourceRoot = ".";

  installPhase = ''
    runHook preInstall
    install -Dm755 tuillem "$out/bin/tuillem"
    runHook postInstall
  '';

  meta = {
    description = "3-pane terminal AI chat client for local and remote LLM endpoints";
    homepage = "https://github.com/seesee/tuillem";
    license = lib.licenses.mit;
    mainProgram = "tuillem";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
