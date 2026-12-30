# shellcheck shell=bash
# Merge the Matugen-generated theme into pigma's config.toml without clobbering
# the settings pigma itself writes there (navigation, border, equalizer, ...).
#
# Matugen renders a fragment with two parts:
#
#   default_theme = "matugen"
#   [[themes]]
#   name = "matugen"
#   ...
#
# A TOML `[[themes]]` table swallows every following top-level key, so the
# theme table must stay at the *end* of the file while `default_theme` must stay
# *before* the first table header. This script therefore:
#   1. strips the old `default_theme` assignment and old `[[themes]]` tables,
#   2. puts `default_theme` above the first table in the remaining config,
#   3. appends the `[[themes]]` table at the very end.
set -eu

theme_file=$1
config_file=$2

[ -f "$theme_file" ] || exit 0
mkdir -p "$(dirname "$config_file")"

if [ ! -f "$config_file" ]; then
  cp "$theme_file" "$config_file"
  exit 0
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# Split the fragment into the top-level line(s) and the [[themes]] table.
grep -E '^[[:space:]]*default_theme[[:space:]]*=' "$theme_file" > "$work/top" || true
awk '/^[[:space:]]*\[\[themes\]\]/{found=1} found' "$theme_file" > "$work/themes" || true

# Remaining config without any theme declaration.
awk '
  /^[[:space:]]*\[\[themes\]\][[:space:]]*$/ { skipping = 1; next }
  skipping && /^[[:space:]]*\[/ { skipping = 0 }
  skipping { next }
  /^[[:space:]]*default_theme[[:space:]]*=/ { next }
  { print }
' "$config_file" > "$work/rest"

# Insert the top-level keys before the first table header.
awk -v topline="$(cat "$work/top")" '
  !inserted && /^[[:space:]]*\[/ {
    if (topline != "") print topline
    print ""
    inserted = 1
  }
  { print }
  END {
    if (!inserted && topline != "") print topline
  }
' "$work/rest" > "$work/body"

{
  cat "$work/body"
  [ -s "$work/themes" ] && { printf '\n'; cat "$work/themes"; }
} > "$work/final"

mv "$work/final" "$config_file"
