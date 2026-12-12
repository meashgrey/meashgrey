{ lib, pkgs, ... }:

let
  version = "1.4.6";

  src = pkgs.fetchFromGitHub {
    owner = "nya-owo";
    repo = "cloudy";
    rev = "1647a4b3fbe1d315c40998e2c3f3cadce40ca5b4";
    hash = "sha256-K/TyIh4DQ60xskDH+spkOzxKR6WXne4CQf5BDjSr+M4=";
  };

  # The binary loads these with dlopen at runtime, so they cannot be linked
  # through NIX_LDFLAGS; they go on the wrapper's LD_LIBRARY_PATH instead.
  runtimeLibs = [
    pkgs.glib
    pkgs.gtk3
    pkgs.pango
    pkgs.cairo
    pkgs.gdk-pixbuf
    pkgs.harfbuzz
    pkgs.fontconfig
    pkgs.libepoxy
    pkgs.libglvnd
    pkgs.libsecret
    pkgs.alsa-lib
    pkgs.pulseaudio
    pkgs.libx11
    pkgs.libxtst
    pkgs.libdbusmenu-gtk3
    pkgs.libayatana-appindicator
    pkgs.gtk-layer-shell
    pkgs.webkitgtk_4_1
  ];
in
pkgs.buildGoLatestModule {
  pname = "cloudy";
  inherit version src;

  vendorHash = "sha256-BsjuvI4bpgpSJKaxlCNmFMqDq+yi8H9u5PmXZKz9AL4=";

  # mcp/ is a separate Go module (cloudy-dev-mcp) that is not part of the app.
  subPackages = [ "." ];

  # The upstream build (go tool mygo build) links these into the binary.
  ldflags = [
    "-s"
    "-w"
    "-X github.com/egoist/mygo.packageName=Cloudy"
    "-X github.com/egoist/mygo.packageVersion=${version}"
    "-X github.com/egoist/mygo.packageIdentifier=io.github.nya-owo.cloud-nya"
    "-X github.com/egoist/mygo.packageFileExtensions=mp3,flac"
    "-X github.com/egoist/mygo.production=1"
  ];

  # Matches `mygo build`'s production tags (devtools off).
  tags = [ "mygo_noinspector" ];

  nativeBuildInputs = [ pkgs.makeWrapper ];

  postInstall = ''
    mkdir -p $out/lib/cloudy/fonts
    cp -r ${src}/resources/fonts/* $out/lib/cloudy/fonts/
    mv $out/bin/netease-music-mygo $out/lib/cloudy/cloudy

    makeWrapper $out/lib/cloudy/cloudy $out/bin/cloudy \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibs} \
      --set-default GDK_BACKEND wayland,x11

    install -Dm644 ${src}/resources/icon.png $out/share/icons/hicolor/512x512/apps/cloudy.png
    install -Dm644 ${src}/resources/icon.png $out/share/pixmaps/cloudy.png
    install -Dm644 /dev/stdin $out/share/applications/cloudy.desktop <<'EOF'
    [Desktop Entry]
    Type=Application
    Name=Cloudy
    Comment=第三方网易云音乐桌面客户端
    Exec=cloudy %U
    Icon=cloudy
    Categories=AudioVideo;Audio;Player;
    Terminal=false
    MimeType=audio/mpeg;audio/flac;
    EOF
  '';

  meta = with lib; {
    description = "原生、轻量的第三方网易云音乐桌面客户端";
    homepage = "https://github.com/nya-owo/cloudy";
    license = licenses.agpl3Only;
    platforms = [ "x86_64-linux" "aarch64-linux" ];
    mainProgram = "cloudy";
  };
}
