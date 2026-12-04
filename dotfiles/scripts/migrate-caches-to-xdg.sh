#!/usr/bin/env bash
# Move per-user tool caches into $XDG_CACHE_HOME and leave a symlink behind at
# the old location. Tools that honour the XDG env vars use the new path; tools
# that hard-code the legacy path still work through the symlink. The move is a
# same-filesystem rename, so it is instant even for multi-gigabyte caches.
#
# Usage: migrate-caches-to-xdg.sh [--dry-run]
set -euo pipefail

dry_run=false
case "${1:-}" in
  --dry-run) dry_run=true ;;
  "") ;;
  *) echo "Usage: ${0##*/} [--dry-run]" >&2; exit 2 ;;
esac

cache_home=${XDG_CACHE_HOME:-"$HOME/.cache"}
home=$HOME

# "<source>|<target>" - target parent dirs are created as needed.
moves=(
  "$home/.gradle|$cache_home/gradle"
  "$home/.npm|$cache_home/npm"
  "$home/.pub-cache|$cache_home/pub"
  "$home/.xmake|$cache_home/xmake"
  "$home/.bun/install/cache|$cache_home/bun/cache"
  "$home/.cargo/registry|$cache_home/cargo/registry"
  "$home/.cargo/git|$cache_home/cargo/git"
  "$home/go/pkg|$cache_home/go/pkg"
)

# Electron keeps its disk caches inside the config dir. Relocate each one so the
# app follows the symlink without needing extra CLI flags.
vscodium_config=$home/.config/VSCodium
for name in "Cache" "Code Cache" "CachedData" "CachedExtensionVSIXs" \
            "CachedProfilesData" "CachedConfigurations" \
            "GPUCache" "DawnWebGPUCache" "DawnGraphiteCache"; do
  moves+=("$vscodium_config/$name|$cache_home/VSCodium/$name")
done

migrate() {
  local src=$1 dst=$2
  if [[ -L $src ]]; then
    printf 'skip (already a symlink): %s -> %s\n' "$src" "$(readlink "$src")"
    return
  fi
  if [[ ! -e $src ]]; then
    printf 'skip (absent): %s\n' "$src"
    return
  fi
  if [[ -e $dst || -L $dst ]]; then
    printf 'REFUSE %s: target already exists: %s\n' "$src" "$dst" >&2
    return 1
  fi
  if [[ ! -d $src ]]; then
    printf 'REFUSE %s: not a directory\n' "$src" >&2
    return 1
  fi
  # Same-filesystem renames are instant; anything else would copy gigabytes.
  if [[ $(stat -c %d "$src") != $(stat -c %d "$cache_home") ]]; then
    printf 'REFUSE %s: %s is on a different filesystem, move would copy data\n' \
      "$src" "$cache_home" >&2
    return 1
  fi
  printf 'move: %s -> %s\n' "$src" "$dst"
  if [[ $dry_run == true ]]; then
    return
  fi
  mkdir -p "$(dirname "$dst")"
  mv -- "$src" "$dst"
  ln -s -- "$dst" "$src"
  printf '  linked: %s -> %s\n' "$src" "$dst"
}

failed=0
for entry in "${moves[@]}"; do
  migrate "${entry%%|*}" "${entry#*|}" || failed=1
done

if (( failed )); then
  echo "One or more caches were not migrated; see the REFUSE lines above." >&2
  exit 1
fi
if [[ $dry_run == true ]]; then
  echo "Dry run: nothing was changed."
fi
