{ config, lib, pkgs, ... }:

let
  ghosttyTheme = "${config.xdg.configHome}/ghostty/themes/dms";
  alacrittyTheme = "${config.xdg.configHome}/alacritty/dank-theme.toml";
in
{
  # Ghostty is the terminal used for the bloom/neon look. Alacritty remains
  # installed as a fallback; it has no shader pipeline, so it cannot render the
  # glyph bloom below.
  programs.ghostty = {
    enable = true;
    settings = {
      # An absolute path lets Ghostty load the theme generated below rather
      # than one of its bundled theme names.
      theme = ghosttyTheme;
      # Cascadia has no CJK glyphs. LXGW WenKai Mono has a smaller optical
      # size than Noto Sans Mono CJK, so Chinese no longer fills the whole
      # line. The codepoint maps pin the exact face instead of letting
      # Ghostty's fallback pick a different CJK font.
      font-family = [ "Cascadia Code NF" "LXGW WenKai Mono" ];
      font-codepoint-map = [
        "U+2E80-U+2FFF=LXGW WenKai Mono"
        "U+3000-U+303F=LXGW WenKai Mono"
        "U+31C0-U+31EF=LXGW WenKai Mono"
        "U+3400-U+4DBF=LXGW WenKai Mono"
        "U+4E00-U+9FFF=LXGW WenKai Mono"
        "U+F900-U+FAFF=LXGW WenKai Mono"
        "U+FE30-U+FE4F=LXGW WenKai Mono"
        "U+FF00-U+FFEF=LXGW WenKai Mono"
        "U+20000-U+2FA1F=LXGW WenKai Mono"
      ];
      font-size = 11;
      # A small amount of extra line height keeps CJK glyphs from touching the
      # cell edges while leaving Latin text compact.
      adjust-cell-height = "12%";
      background-opacity = 0.91;
      background-blur = true;
      window-padding-x = 14;
      window-padding-y = 14;
      window-decoration = false;
      cursor-style = "block";
      cursor-style-blink = false;
      mouse-hide-while-typing = true;
      confirm-close-surface = false;
      custom-shader = "${config.xdg.configHome}/ghostty/shaders/bloom.glsl";
      custom-shader-animation = false;
    };
  };

  xdg.configFile."ghostty/shaders/bloom.glsl".source = ./ghostty/shaders/bloom.glsl;

  # DMS writes the Alacritty theme on every wallpaper change. Ghostty cannot
  # read that TOML directly, so translate it into a Ghostty theme file.
  home.activation.installGhosttyTheme = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    theme=${lib.escapeShellArg ghosttyTheme}
    if [ -f ${lib.escapeShellArg alacrittyTheme} ]; then
      run ${pkgs.python3}/bin/python3 ${./dms/alacritty-to-ghostty.py} ${lib.escapeShellArg alacrittyTheme} "$theme" || true
    fi
    if [ ! -e "$theme" ]; then
      run install -D -m 644 ${./ghostty/themes/dms} "$theme"
    fi
  '';

  systemd.user.services.dms-ghostty-theme = {
    Unit = {
      Description = "Generate Ghostty theme from DMS Alacritty colors";
      After = [ "graphical-session.target" ];
    };
    Service = {
      Type = "oneshot";
      ExecStart = "${pkgs.python3}/bin/python3 ${./dms/alacritty-to-ghostty.py} ${lib.escapeShellArg alacrittyTheme} ${lib.escapeShellArg ghosttyTheme}";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  systemd.user.paths.dms-ghostty-theme = {
    Unit.Description = "Watch DMS Alacritty theme for Ghostty updates";
    Path.PathChanged = alacrittyTheme;
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
