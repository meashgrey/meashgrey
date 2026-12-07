{
  lib,
  stdenv,
  fetchgit,
  rustPlatform,
  cargo,
  rustc,
  pkg-config,
  alsa-lib,
  lld,
  makeWrapper,
}:

rustPlatform.buildRustPackage rec {
  pname = "pigma";
  version = "0.3.0-unstable";

  # Local fork: adds hot-reloading of the theme when config.toml is rewritten by
  # an external colour-scheme generator (Matugen / pywal).
  # Branch: feat/hot-reload-theme
  src = fetchgit {
    url = "https://github.com/meashgrey/opensource-akirco__pigma";
    rev = "1d1f0a57c90ec83d0ff6207dfb18b83e75b5f0d2";
    fetchSubmodules = true;
    hash = "sha256-iYO2TeM9M8LHzwEK0nB21YY6DDOFKKkJyxSmVJgxySI=";
  };

  cargoLock.lockFile = "${src}/Cargo.lock";

  nativeBuildInputs = [
    pkg-config
    lld
    makeWrapper
  ];

  buildInputs = [
    alsa-lib
  ];

  # The repo's .cargo/config.toml forces `-fuse-ld=lld`; that is fine because
  # lld is in nativeBuildInputs. The upstream crate denies
  # `unused_crate_dependencies`, which rustc 1.99 now also applies to the thin
  # bin target — upstream itself does not build on 1.99 without this.
  env.RUSTFLAGS = "-A unused_crate_dependencies";

  # The upstream test suite includes an "isolated pagination" case that spawns
  # a child process to make a real network request. That cannot work in the Nix
  # build sandbox, so skip the test phase; the binary is what we ship.
  doCheck = false;

  postInstall = ''
    wrapProgram "$out/bin/pigma" \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [ alsa-lib ]}
  '';

  meta = {
    description = "NetEase Cloud Music TUI client (local fork with theme hot-reload)";
    homepage = "https://github.com/meashgrey/opensource-akirco__pigma";
    license = lib.licenses.asl20;
    mainProgram = "pigma";
    platforms = [ "x86_64-linux" ];
  };
}
