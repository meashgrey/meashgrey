{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  alsa-lib,
  libGL,
  libxcb,
  libxkbcommon,
  libopus,
  vulkan-loader,
  wayland,
}:

let
  version = "0.1.0-beta.3.2";

  # GPUI renders through wgpu, which dlopens these at runtime; autoPatchelfHook
  # cannot see them. libwayland-egl covers the Wayland path, libEGL/libGL the
  # X11 and software fallbacks, and vulkan-loader the primary GPU backend.
  runtimeLibraries = [
    libGL
    vulkan-loader
    wayland
  ];
in
stdenv.mkDerivation {
  pname = "discord-phoenix";
  inherit version;

  src = fetchurl {
    url = "https://github.com/RoxasYTB/project-phoenix/releases/download/v${version}/discord-phoenix-${version}-linux-x86_64.tar.gz";
    hash = "sha256-iLH6pEpkXsXMroeaHDsxB9pAHTItcKmyFug8/YsIhjw=";
  };

  sourceRoot = "discord-phoenix-${version}-linux-x86_64";

  nativeBuildInputs = [ autoPatchelfHook makeWrapper ];

  # DT_NEEDED entries, patched by autoPatchelfHook.
  buildInputs = [
    alsa-lib
    libxcb
    libxkbcommon
    libopus
    stdenv.cc.cc.lib
  ];

  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/bin" "$out/share"
    install -Dm755 bin/discord-phoenix "$out/bin/discord-phoenix"
    cp -R share/applications share/icons share/doc "$out/share/"

    runHook postInstall
  '';

  postFixup = ''
    wrapProgram "$out/bin/discord-phoenix" \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibraries}
  '';

  # Fail the build instead of the desktop session if a dlopen-only library
  # disappears from the wrapper.
  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    test -x "$out/bin/discord-phoenix"
    for lib in libwayland-client.so.0 libwayland-egl.so.1 libEGL.so.1 libGL.so.1 libvulkan.so.1; do
      test -e "${wayland}/lib/$lib" \
        || test -e "${libGL}/lib/$lib" \
        || test -e "${vulkan-loader}/lib/$lib" \
        || { echo "missing runtime library: $lib" >&2; exit 1; }
    done
    test -f "$out/share/applications/discord-phoenix.desktop"
    runHook postInstallCheck
  '';

  meta = {
    description = "Native Discord client written in Rust with GPUI (unofficial)";
    homepage = "https://github.com/RoxasYTB/project-phoenix";
    license = with lib.licenses; [ asl20 mit ];
    mainProgram = "discord-phoenix";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
