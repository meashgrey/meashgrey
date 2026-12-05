{ pkgs }:

let
  archive = pkgs.fetchurl {
    url = "https://github.com/SakibShahariar/material-bibata-cursor/releases/download/v1.5.0/bibata-material-dark-v1.5.0.tar.gz";
    hash = "sha256-igz93WB4fGWgeM5JS1cIwdaPPldhGP3gcBlJ7bQMugQ=";
  };

  # Qt's Wayland cursor code (6.6, which WeChat bundles) asks Xcursor for
  # `size * ceil(devicePixelRatio)` pixels, then divides the result by that
  # integer scale. If the theme has no image of exactly that size, Qt decides
  # the bitmap is too small, drops the scale to 1 and draws it 1:1, which is
  # why the pointer inflates in WeChat on a 1.25x output.
  #
  # Bibata ships 12..96 in coarse steps, so most `logical * 2` sizes are
  # missing. Fill in the physical sizes for every logical size 20..36 (the
  # range the DMS cursor slider is actually used in) that Bibata lacks. Every
  # added image costs ~4 * size^2 bytes in each of the theme's 56 cursor
  # files, so restrict the list instead of generating every possible size.
  extraSizes = [ 40 44 46 50 52 56 58 62 68 70 ];
in
pkgs.runCommand "material-bibata-cursors-1.5.0" {
  nativeBuildInputs = [ pkgs.python3 ];
} ''
  mkdir -p "$out/share/icons"
  tar -xzf ${archive} --strip-components=1 -C "$out/share/icons"
  chmod -R u+w "$out/share/icons"
  python3 ${./add-cursor-sizes.py} "$out/share/icons" ${toString extraSizes}
''
