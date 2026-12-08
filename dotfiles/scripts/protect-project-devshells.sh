#!/usr/bin/env bash
set -euo pipefail

# Keep each project's dev shell in the Nix store alive across garbage collection. The profile path
# and slug must match the `dev` fish function so entering a shell reuses the protected generation
# instead of allocating a new one every time.
projects_dir="${PROJECTS_DIR:-$HOME/Projects}"
profile_dir="${XDG_STATE_HOME:-$HOME/.local/state}/nix/project-devshells"
system="$(nix eval --raw --impure --expr 'builtins.currentSystem')"

if [[ ! -d "$projects_dir" ]]; then
  echo "Projects directory not found: $projects_dir" >&2
  exit 1
fi

mkdir -p "$profile_dir"

while IFS= read -r -d '' flake; do
  project="$(dirname "$flake")"
  relative="${project#"$projects_dir"/}"
  slug="${relative//\//--}"
  slug="${slug// /-}"
  profile="$profile_dir/$slug"

  if ! grep -q 'devShells' "$flake"; then
    echo "skip (no default devShell): $relative"
    continue
  fi

  echo "Protecting devShell: $relative"
  # One nested flake may be untracked or broken; that must not stop the remaining projects.
  if ! nix develop --profile "$profile" "$project#devShells.$system.default" --command true; then
    echo "skip (cannot build devShell): $relative" >&2
    continue
  fi
  # A changed environment creates a numbered generation; keep only the current link so the
  # directory does not accumulate one symlink per rebuild.
  nix profile wipe-history --profile "$profile" >/dev/null 2>&1
done < <(find "$projects_dir" -path '*/.git' -prune -o -path '*/.temp' -prune -o -type f -name flake.nix -print0 | sort -z)
