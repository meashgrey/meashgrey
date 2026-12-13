{ config, lib, pkgs, ... }:

let
  tmuxTheme = "${config.xdg.configHome}/tmux/theme.conf";
  alacrittyTheme = "${config.xdg.configHome}/alacritty/dank-theme.toml";

  reloadTmux = pkgs.writeShellScript "dms-tmux-theme-reload" ''
    set -eu
    ${pkgs.python3}/bin/python3 ${./dms/alacritty-to-tmux.py} \
      ${lib.escapeShellArg alacrittyTheme} ${lib.escapeShellArg tmuxTheme}
    if ${pkgs.tmux}/bin/tmux list-sessions >/dev/null 2>&1; then
      ${pkgs.tmux}/bin/tmux source-file ${lib.escapeShellArg tmuxTheme} || true
    fi
  '';
in
{
  programs.tmux = {
    enable = true;
    extraConfig = ''
      source-file ${tmuxTheme}

      set -g default-terminal "tmux-256color"
      set -ag terminal-overrides ",*:RGB"

      set -g history-limit 10000
      set -g base-index 1
      setw -g pane-base-index 1
      set -g renumber-windows on
      set -g mouse on
      set -g focus-events on
      set -g set-clipboard on
      set -g escape-time 10
      set -g status-interval 5
      set -g status-justify left
      set -g status-left-length 40
      set -g status-right-length 80

      bind | split-window -h
      bind - split-window -v
      bind r source-file ~/.config/tmux/tmux.conf \; display "tmux config reloaded"
    '';
  };

  # DMS writes the Alacritty theme on every wallpaper change. Generate the
  # matching tmux theme from it and reload any running server.
  home.activation.installTmuxTheme = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    theme=${lib.escapeShellArg tmuxTheme}
    if [ -f ${lib.escapeShellArg alacrittyTheme} ]; then
      run ${pkgs.python3}/bin/python3 ${./dms/alacritty-to-tmux.py} ${lib.escapeShellArg alacrittyTheme} "$theme" || true
    fi
    if [ ! -e "$theme" ]; then
      run install -D -m 644 ${./tmux/theme.conf} "$theme"
    fi
  '';

  home.activation.reloadTmuxTheme = lib.hm.dag.entryAfter [ "installTmuxTheme" ] ''
    if ${pkgs.tmux}/bin/tmux list-sessions >/dev/null 2>&1; then
      ${pkgs.tmux}/bin/tmux source-file ${lib.escapeShellArg tmuxTheme} || true
    fi
  '';

  systemd.user.services.dms-tmux-theme = {
    Unit = {
      Description = "Generate tmux theme from DMS Alacritty colors";
      After = [ "graphical-session.target" ];
    };
    Service = {
      Type = "oneshot";
      ExecStart = reloadTmux;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  systemd.user.paths.dms-tmux-theme = {
    Unit.Description = "Watch DMS Alacritty theme for tmux updates";
    Path.PathChanged = alacrittyTheme;
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
