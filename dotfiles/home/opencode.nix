{ config, lib, pkgs, ... }:

let
  opencodeTheme = "${config.xdg.configHome}/opencode/themes/dms.json";
  opencodeCli = "${config.xdg.configHome}/opencode/cli.json";
  alacrittyTheme = "${config.xdg.configHome}/alacritty/dank-theme.toml";

  refresh = pkgs.writeShellScript "dms-opencode-theme" ''
    set -eu
    ${pkgs.python3}/bin/python3 ${./dms/alacritty-to-opencode.py} \
      ${lib.escapeShellArg alacrittyTheme} ${lib.escapeShellArg opencodeTheme}
    ${pkgs.python3}/bin/python3 ${./opencode/merge-cli.py} \
      ${lib.escapeShellArg opencodeCli}
  '';
in
{
  # OpenCode's TUI theme lives in cli.json, separate from opencode.json.
  # The generated theme uses "transparent" for every background surface, so
  # Ghostty's wallpaper/background shows through.
  home.activation.installOpenCodeTheme = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    theme=${lib.escapeShellArg opencodeTheme}
    if [ -f ${lib.escapeShellArg alacrittyTheme} ]; then
      run ${pkgs.python3}/bin/python3 ${./dms/alacritty-to-opencode.py} ${lib.escapeShellArg alacrittyTheme} "$theme" || true
    fi
    if [ ! -e "$theme" ]; then
      run install -D -m 644 ${./opencode/theme.json} "$theme"
    fi
    run ${pkgs.python3}/bin/python3 ${./opencode/merge-cli.py} ${lib.escapeShellArg opencodeCli}
  '';

  systemd.user.services.dms-opencode-theme = {
    Unit = {
      Description = "Generate OpenCode theme from DMS Alacritty colors";
      After = [ "graphical-session.target" ];
    };
    Service = {
      Type = "oneshot";
      ExecStart = refresh;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  systemd.user.paths.dms-opencode-theme = {
    Unit.Description = "Watch DMS Alacritty theme for OpenCode updates";
    Path.PathChanged = alacrittyTheme;
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
