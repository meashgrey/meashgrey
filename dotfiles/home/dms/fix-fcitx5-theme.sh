#!/usr/bin/env bash
# DMS generates the Fcitx5 theme with SVG images (panel.svg, highlight.svg).
# The Fcitx5 daemon can render those itself (it links librsvg), but Qt only
# bundles PNG/JPEG readers. Apps that draw the candidate window themselves --
# Qt's ClientSideInputPanel, which WeChat uses -- fail to load the SVG and fall
# back to Fcitx5's default white panel.
#
# Rasterise the images to PNG and point theme.conf at them. DMS rewrites
# theme.conf (back to .svg) whenever the wallpaper palette changes, so this is
# driven by a systemd path unit watching the theme directory, not just once.
#
# Rewriting theme.conf is also what makes a running client pick up the new
# theme: clients watch theme.conf, not classicui.conf.
set -eu

theme_dir="${1:-${XDG_DATA_HOME:-$HOME/.local/share}/fcitx5/themes/dms}"
conf="$theme_dir/theme.conf"
rsvg="${rsvgConvert:-rsvg-convert}"

[ -f "$conf" ] || exit 0
command -v "$rsvg" >/dev/null 2>&1 || exit 0

changed=false
for svg in "$theme_dir"/*.svg; do
  [ -e "$svg" ] || continue
  png="${svg%.svg}.png"
  # Re-render only when the SVG is newer, so repeated runs are cheap.
  if [ ! -f "$png" ] || [ "$svg" -nt "$png" ]; then
    "$rsvg" -o "$png" "$svg"
    changed=true
  fi
done

tmp="$(mktemp "$conf.XXXXXX")"
trap 'rm -f "$tmp"' EXIT
sed -E 's/^(Image=.*)\.svg$/\1.png/' "$conf" > "$tmp"

if ! cmp -s "$tmp" "$conf"; then
  # mktemp creates 0600; the theme is not a secret, keep it readable like the
  # original that DMS writes.
  chmod 644 "$tmp"
  mv -f "$tmp" "$conf"
  changed=true
fi

if [ "$changed" = true ] && [ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
  if command -v dbus-send >/dev/null 2>&1; then
    dbus-send --session --type=method_call \
      --dest=org.fcitx.Fcitx5 /controller \
      org.fcitx.Fcitx.Controller1.ReloadAddonConfig string:classicui \
      >/dev/null 2>&1 || true
  fi
fi
