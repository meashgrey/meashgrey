{ config, lib, pkgs, inputs, ... }:

let
  bibataThemes = import ./dms/bibata-cursors.nix { inherit pkgs; };
  cursorHook = pkgs.writeShellScript "dms-bibata-cursor" ''
    set -eu
    color="$(${pkgs.coreutils}/bin/cat ${lib.escapeShellArg "${config.xdg.configHome}/matugen/bibata-color"})"
    name="$(${pkgs.python3}/bin/python3 ${./dms/bibata-color-match.py} "$color" ${./dms/bibata-themes.json})"
    theme="Bibata-Material-$name"
    file=${lib.escapeShellArg "${config.xdg.configHome}/niri/bibata-cursor.kdl"}
    tmp="$(${pkgs.coreutils}/bin/mktemp "$file.XXXXXX")"
    printf 'cursor {\n    xcursor-theme "%s"\n}\n' "$theme" > "$tmp"
    ${pkgs.coreutils}/bin/mv -f "$tmp" "$file"
    cursor_dir=${lib.escapeShellArg "${config.home.homeDirectory}/.icons/default"}
    cursor_index="$cursor_dir/index.theme"
    ${pkgs.coreutils}/bin/mkdir -p "$cursor_dir"
    if [ ! -e "$cursor_index" ] && [ ! -L "$cursor_index" ] ||
       { [ -f "$cursor_index" ] && [ ! -L "$cursor_index" ] && ${pkgs.gnugrep}/bin/grep -Fxq 'Comment=Managed by DMS Bibata' "$cursor_index"; }; then
      cursor_tmp="$(${pkgs.coreutils}/bin/mktemp "$cursor_dir/index.theme.XXXXXX")"
      printf '[Icon Theme]\nName=Default\nComment=Managed by DMS Bibata\nInherits=%s\n' "$theme" > "$cursor_tmp"
      ${pkgs.coreutils}/bin/mv -f "$cursor_tmp" "$cursor_index"
    else
      echo "Preserving existing cursor default: $cursor_index" >&2
    fi
    ${pkgs.glib}/bin/gsettings set org.gnome.desktop.interface cursor-theme "$theme" || true
    # Long-lived children of the user manager (terminals, the DMS shell) inherit
    # the session environment. Keep its XCURSOR_THEME in sync so apps started
    # from an old terminal do not keep the previous theme.
    if ${pkgs.systemd}/bin/systemctl --user show-environment >/dev/null 2>&1; then
      ${pkgs.systemd}/bin/systemctl --user set-environment XCURSOR_THEME="$theme" || true
    fi
  '';
  kittyThemeHook = pkgs.writeShellScript "matugen-kitty-reload" ''
    set -eu
    [ -n "''${XDG_RUNTIME_DIR:-}" ] || exit 0
    for socket in "$XDG_RUNTIME_DIR"/kitty-*; do
      [ -S "$socket" ] || continue
      ${pkgs.kitty}/bin/kitty @ --to "unix:$socket" set-colors --all \
        ${lib.escapeShellArg "${config.xdg.configHome}/kitty/matugen.conf"} || true
    done
  '';
  # Matugen renders the theme block to matugen/pigma-theme.toml; splice it into
  # pigma's own config.toml, keeping the settings pigma writes there.
  pigmaThemeHook = pkgs.writeShellScript "matugen-pigma-theme" ''
    set -eu
    ${pkgs.bash}/bin/bash ${./matugen/merge-pigma-theme.sh} \
      ${lib.escapeShellArg "${config.xdg.configHome}/matugen/pigma-theme.toml"} \
      ${lib.escapeShellArg "${config.xdg.configHome}/pigma/config.toml"}
  '';
  # btop re-reads the active theme file on SIGUSR2 (the same code path as
  # Ctrl+R), so a running btop picks up the new wallpaper colours without a
  # restart.
  btopThemeHook = pkgs.writeShellScript "matugen-btop-reload" ''
    ${pkgs.procps}/bin/pkill -USR2 -x btop || true
  '';
  # KDE apps (Okular, Kate, ...) read inline colours from kdeglobals, not the
  # scheme file referenced by `[General] ColorScheme`. Matugen only rewrites
  # DankMatugen.colors, so copy its values into kdeglobals on every wallpaper
  # change. This does not touch running windows: KDE applications read the
  # palette once at startup and cannot be rethemed in place, so a restart would
  # be required for an already-open window. The new colours therefore show up
  # the next time an application is launched.
  kdeGlobalsApply = pkgs.writeShellScript "matugen-kde-colors" ''
    exec ${pkgs.python3}/bin/python3 ${./dms/apply-kde-color-scheme.py} \
      ${lib.escapeShellArg "${config.xdg.dataHome}/color-schemes/DankMatugen.colors"} \
      ${lib.escapeShellArg "${config.xdg.configHome}/kdeglobals"}
  '';
  # DMS writes the Fcitx5 theme with SVG panel images. WeChat draws the
  # candidate window itself with Qt's bundled image readers, which cannot read
  # SVG, so it falls back to a white panel. Convert the images to PNG and point
  # theme.conf at them; see fix-fcitx5-theme.sh.
  fcitx5ThemeDir = "${config.xdg.dataHome}/fcitx5/themes/dms";
  fcitx5ThemeFix = pkgs.writeShellScript "dms-fcitx5-theme-png" ''
    export PATH=${lib.makeBinPath [ pkgs.librsvg pkgs.dbus pkgs.coreutils pkgs.gnused pkgs.diffutils ]}:"$PATH"
    exec ${pkgs.bash}/bin/bash ${./dms/fix-fcitx5-theme.sh} ${lib.escapeShellArg fcitx5ThemeDir}
  '';
in {
  home.packages = [ bibataThemes ];
  dconf.settings."org/gnome/desktop/interface".gtk-theme = "adw-gtk3";

  systemd.user.services.dms-gtk-colors = {
    Unit = {
      Description = "Apply DMS colors to GTK themes";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      Type = "oneshot";
      ExecStart = pkgs.writeShellScript "apply-dms-gtk-colors" ''
        export PATH=${lib.makeBinPath [ pkgs.coreutils pkgs.gnugrep pkgs.gnused pkgs.glib pkgs.bash ]}:"$PATH"
        if [ -f ${lib.escapeShellArg "${config.xdg.configHome}/gtk-4.0/dank-colors.css"} ]; then
          script=${inputs.dms.packages.${pkgs.stdenv.hostPlatform.system}.default}/share/quickshell/dms/scripts/gtk.sh
          "$script" ${lib.escapeShellArg config.xdg.configHome} apply
          mode="$(${pkgs.glib}/bin/gsettings get org.gnome.desktop.interface color-scheme || true)"
          light=false
          case "$mode" in *prefer-light*) light=true;; esac
          "$script" ${lib.escapeShellArg config.xdg.configHome} patch "$light"
        fi
      '';
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  # Rasterise the Fcitx5 theme images to PNG once per login and whenever DMS
  # regenerates the theme (wallpaper colour change).
  systemd.user.services.dms-fcitx5-theme = {
    Unit = {
      Description = "Convert the DMS Fcitx5 theme images to PNG for Qt clients";
      After = [ "graphical-session.target" ];
    };
    Service = {
      Type = "oneshot";
      ExecStart = fcitx5ThemeFix;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
  systemd.user.paths.dms-fcitx5-theme = {
    Unit.Description = "Watch the DMS Fcitx5 theme for regeneration";
    Path.PathChanged = fcitx5ThemeDir;
    Install.WantedBy = [ "graphical-session.target" ];
  };
  xdg.configFile."matugen/config.toml".text = ''
    [config]
    [templates.bibata]
    input_path = '${config.xdg.configHome}/matugen/templates/bibata-color.txt'
    output_path = '${config.xdg.configHome}/matugen/bibata-color'
    post_hook = '${cursorHook}'

    [templates.kitty]
    input_path = '${config.xdg.configHome}/matugen/templates/kitty.conf'
    output_path = '${config.xdg.configHome}/kitty/matugen.conf'
    post_hook = '${kittyThemeHook}'

    [templates.pigma]
    input_path = '${config.xdg.configHome}/matugen/templates/pigma-theme.toml'
    output_path = '${config.xdg.configHome}/matugen/pigma-theme.toml'
    post_hook = '${pigmaThemeHook}'

    [templates.btop]
    input_path = '${config.xdg.configHome}/matugen/templates/btop.theme'
    output_path = '${config.xdg.configHome}/btop/themes/dms.theme'
    post_hook = '${btopThemeHook}'

    # DMS writes DankMatugen.colors itself; this template only exists so the
    # post_hook below runs on every wallpaper change and copies those values
    # into kdeglobals for KDE applications.
    [templates.kdeglobals]
    input_path = '${config.xdg.configHome}/matugen/templates/kde-noop.txt'
    output_path = '${config.xdg.configHome}/matugen/kde-noop.txt'
    post_hook = '${kdeGlobalsApply}'
  '';
  xdg.configFile."matugen/templates/bibata-color.txt".text = "{{colors.primary.default.hex}}";
  xdg.configFile."matugen/templates/kitty.conf".source = ./dms/kitty.conf;
  xdg.configFile."matugen/templates/pigma-theme.toml".source = ./matugen/pigma-theme.toml;
  xdg.configFile."matugen/templates/btop.theme".source = ./dms/btop.theme;
  # Matugen requires an existing input template; the content is unused because
  # the hook only reads DMS's own DankMatugen.colors.
  xdg.configFile."matugen/templates/kde-noop.txt".text = "kde\n";

  # Keep desktop-managed settings writable while adding DMS color integration.
  home.activation.configureDmsAppColors = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${pkgs.python3}/bin/python3 ${./dms/configure-app-colors.py} \
      ${lib.escapeShellArg config.xdg.configHome}

    # KDE Frameworks apps (including Okular) read their active scheme from
    # kdeglobals. Declare the scheme, then copy its colours in as inline values
    # so a wallpaper change is reflected even before matugen runs again.
    run ${pkgs.kdePackages.kconfig}/bin/kwriteconfig6 \
      --file kdeglobals --group General --key ColorScheme DankMatugen
    if [ -f ${lib.escapeShellArg "${config.xdg.dataHome}/color-schemes/DankMatugen.colors"} ]; then
      run ${kdeGlobalsApply}
    fi
  '';

  # Install defaults only if no user configuration exists.
  home.activation.installDmsSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    configDir=${lib.escapeShellArg config.xdg.configHome}/DankMaterialShell
    targetFile="$configDir/settings.json"
    run mkdir -p "$configDir"
    if [ ! -e "$targetFile" ] && [ ! -L "$targetFile" ]; then
      run install -m 644 ${./dms/settings.json} "$targetFile"
    fi
  '';

  # btop owns btop.conf but the theme is ours. Point color_theme at the
  # generated "dms" theme on activation; btop keeps the rest of the file.
  home.activation.setBtopTheme = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    btop_conf=${lib.escapeShellArg "${config.xdg.configHome}/btop/btop.conf"}
    run mkdir -p ${lib.escapeShellArg "${config.xdg.configHome}/btop/themes"}
    if [ -f "$btop_conf" ]; then
      run ${pkgs.gnused}/bin/sed -i -E 's/^color_theme[[:space:]]*=.*/color_theme = "dms"/' "$btop_conf"
      if ! ${pkgs.gnugrep}/bin/grep -q '^color_theme[[:space:]]*=[[:space:]]*"dms"' "$btop_conf"; then
        run printf 'color_theme = "dms"\n' >> "$btop_conf"
      fi
    fi
  '';
}
