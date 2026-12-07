#!/usr/bin/env bash
# DMS generates the Fcitx5 theme with SVG images (panel.svg, highlight.svg).
# The Fcitx5 daemon can render those itself (it links librsvg), but Qt only
# bundles PNG/JPEG readers. Apps that draw the candidate window themselves --
# Qt's ClientSideInputPanel, which WeChat uses -- fail to load the SVG and fall
# back to Fcitx5's default white panel.
#
# Rasterise the images to PNG and point theme.conf at them. DMS rewrites the
# theme whenever the wallpaper palette changes, so a systemd path unit runs
# this on every regeneration.
#
# The tricky part is notification. Clients (Qt's FcitxTheme, GTK's
# ClassicUIConfig) watch theme.conf and reload only when that file changes.
# Matugen writes theme.conf *first*, then the SVGs. Converting too early
# therefore turns the still-old SVG into PNG and rewrites theme.conf (clients
# reload with the new text colours but the stale background); the later SVG
# write re-renders the PNG but leaves theme.conf byte-identical, so clients are
# never told to reload and the old background image sticks around forever.
#
# This script avoids that by:
#   1. Waiting until the SVGs are at least as new as theme.conf and stable, so
#      it converts the finished images instead of an intermediate state.
#   2. Touching theme.conf whenever a PNG was re-rendered, even if its content
#      did not change, so watchers reload and pick up the new background. The
#      touch uses the SVG's mtime (not "now") so it does not look newer than
#      the sources and does not cause the path unit to wait on the next run.
set -eu

theme_dir="${1:-${XDG_DATA_HOME:-$HOME/.local/share}/fcitx5/themes/dms}"
conf="$theme_dir/theme.conf"
rsvg="${rsvgConvert:-rsvg-convert}"

[ -f "$conf" ] || exit 0
command -v "$rsvg" >/dev/null 2>&1 || exit 0

# The path unit can fire several times for one Matugen run (theme.conf, then
# each SVG). Serialise concurrent invocations so they do not interleave reads
# and writes; a later run still sees the finished result.
if command -v flock >/dev/null 2>&1; then
  exec 9>"${TMPDIR:-/tmp}/dms-fcitx5-theme.lock"
  flock -w 20 9 || exit 0
fi

newest_svg_mtime() {
  local newest=0 mtime
  for svg in "$theme_dir"/*.svg; do
    [ -e "$svg" ] || continue
    mtime="$(stat -c %Y "$svg")"
    [ "$mtime" -gt "$newest" ] && newest="$mtime"
  done
  printf '%s' "$newest"
}

needs_render() {
  local svg png
  for svg in "$theme_dir"/*.svg; do
    [ -e "$svg" ] || continue
    png="${svg%.svg}.png"
    if [ ! -f "$png" ] || [ "$svg" -nt "$png" ]; then
      return 0
    fi
  done
  return 1
}

newest="$(newest_svg_mtime)"
conf_mtime="$(stat -c %Y "$conf")"

# Wait for Matugen to finish writing the SVGs after theme.conf. This only
# sleeps when something actually looks in-flight (there is rendering to do, or
# theme.conf is newer than the newest SVG), so the run triggered by our own
# touch returns immediately.
if needs_render || [ "$conf_mtime" -gt "$newest" ]; then
  prev=""
  stable=0
  for _ in $(seq 1 30); do
    now="$(newest_svg_mtime)"
    if [ "$now" -ge "$conf_mtime" ] && [ "$now" = "$prev" ]; then
      stable=$((stable + 1))
      [ "$stable" -ge 2 ] && break
    else
      stable=0
    fi
    prev="$now"
    sleep 0.1
  done
  newest="$(newest_svg_mtime)"
fi

rendered=false
for svg in "$theme_dir"/*.svg; do
  [ -e "$svg" ] || continue
  png="${svg%.svg}.png"
  # Re-render only when the SVG is newer, so repeated runs are cheap.
  if [ ! -f "$png" ] || [ "$svg" -nt "$png" ]; then
    "$rsvg" -o "$png" "$svg"
    rendered=true
  fi
done

tmp="$(mktemp "${TMPDIR:-/tmp}/dms-fcitx5-theme.XXXXXX")"
trap 'rm -f "$tmp"' EXIT
sed -E 's/^(Image=.*)\.svg$/\1.png/' "$conf" > "$tmp"

changed=false
if ! cmp -s "$tmp" "$conf"; then
  # mktemp creates 0600; the theme is not a secret, keep it readable like the
  # original that DMS writes.
  chmod 644 "$tmp"
  mv -f "$tmp" "$conf"
  changed=true
elif [ "$rendered" = true ]; then
  # Content is already correct but the background pixels changed. Bump the
  # mtime so the clients' file watchers fire and reload the new image.
  changed=true
fi

if [ "$changed" = true ]; then
  # Normalise the mtime to the newest source so a follow-up run does not think
  # theme.conf is newer than its inputs and wait again.
  [ "$newest" -gt 0 ] && touch -d "@$newest" "$conf"

  if [ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ] && command -v dbus-send >/dev/null 2>&1; then
    dbus-send --session --type=method_call \
      --dest=org.fcitx.Fcitx5 /controller \
      org.fcitx.Fcitx.Controller1.ReloadAddonConfig string:classicui \
      >/dev/null 2>&1 || true
  fi
fi
