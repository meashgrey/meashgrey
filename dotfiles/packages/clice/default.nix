# clice (https://github.com/clice-io/clice) is not in nixpkgs yet. Upstream ships
# a fully static musl build that bundles its own clang resource directory, which
# is exactly what a NixOS binary package wants: no patchelf, no glibc pairing.
# The tarball layout (bin/clice + lib/clang) is preserved below because the
# binary resolves its clang resources relative to its own path.
#
# To bump: read the tag from
#   gh api repos/clice-io/clice/releases/latest --jq .tag_name
# replace version + hash (nix hash file --type sha256 --sri <tarball>), and add
# an aarch64-linux asset entry if that machine ever needs it.
{ lib, stdenvNoCC, fetchurl }:

let
  version = "1.2.0";

  asset =
    if stdenvNoCC.hostPlatform.system == "x86_64-linux" then
      "x86_64-unknown-linux-musl"
    else
      throw "clice: no prebuilt binary for ${stdenvNoCC.hostPlatform.system}";
in
stdenvNoCC.mkDerivation {
  pname = "clice";
  inherit version;

  src = fetchurl {
    url = "https://github.com/clice-io/clice/releases/download/v${version}/clice-${version}.${asset}.tar.gz";
    hash = "sha256-Sxljq07Rz5dhQtJxoD1WaAXMrjyXtqUrx27qjR+EcI0=";
  };

  sourceRoot = "clice";

  installPhase = ''
    runHook preInstall
    install -Dm755 bin/clice $out/bin/clice
    cp -r lib $out/lib
    install -Dm644 clice.toml $out/share/clice/clice.toml
    runHook postInstall
  '';

  meta = {
    description = "C/C++ language server built on Clang, with crash-isolated workers and C++20 modules";
    homepage = "https://github.com/clice-io/clice";
    license = lib.licenses.asl20;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    mainProgram = "clice";
    platforms = [ "x86_64-linux" ];
  };
}
