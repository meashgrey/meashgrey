#!/usr/bin/env bash
set -euo pipefail

usage() {
  printf 'Usage: %s [--dry-run] [--pull-only]\n' "${0##*/}"
}

dry_run=false
pull_only=false
for arg in "$@"; do
  case "$arg" in
    --dry-run) dry_run=true ;;
    --pull-only) pull_only=true ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
  esac
done

repo_dir=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
config_dir=${XDG_CONFIG_HOME:-"$HOME/.config"}
missing=0
changed=0
update_message=Updating
skill_args=()
if [[ $dry_run == true ]]; then
  update_message='Would update'
  skill_args+=(--dry-run)
fi

sync_file() {
  local source=$1 target=$2
  if [[ ! -f "$source" ]]; then
    printf 'Missing, skipped: %s\n' "$source" >&2
    missing=1
    return
  fi
  if [[ -f "$target" ]] && cmp -s -- "$source" "$target"; then
    printf 'Unchanged: %s\n' "${target#"$repo_dir"/}"
    return
  fi
  printf '%s: %s\n' "$update_message" "${target#"$repo_dir"/}"
  changed=1
  if [[ $dry_run == false ]]; then
    mkdir -p -- "$(dirname -- "$target")"
    cp -- "$source" "$target"
  fi
}

sync_file "$config_dir/niri/config.kdl" "$repo_dir/home/niri/config.kdl"
for fragment in alttab binds cursor layout outputs; do
  sync_file "$config_dir/niri/dms/$fragment.kdl" "$repo_dir/home/niri/dms/$fragment.kdl"
done
sync_file "$config_dir/DankMaterialShell/settings.json" "$repo_dir/home/dms/settings.json"
# The Fcitx5 profile is generated from `i18n.inputMethod.fcitx5.settings` in
# modules/input-method.nix (written to /etc/xdg/fcitx5/profile). There is no
# repository seed any more, so do not try to sync the live user copy back.
sync_file "$config_dir/VSCodium/User/settings.json" "$repo_dir/home/vscodium/settings.json"
sync_file "$config_dir/VSCodium/User/keybindings.json" "$repo_dir/home/vscodium/keybindings.json"
"$repo_dir/scripts/sync-codex-skills.sh" "${skill_args[@]}"

if (( missing )); then
  printf 'Some files were missing; existing repository files were preserved.\n' >&2
  exit 1
fi
if (( changed )); then
  printf 'Review synced settings, monitor configuration, and skill content before sharing or using on another machine.\n'
fi

if [[ $dry_run == true ]]; then
  if [[ $pull_only == true ]]; then
    printf 'Would pull desktop settings, VSCodium settings, and Codex skills into the repository only.\n'
  else
    printf 'Would copy the configuration to /etc/nixos (excluding .git and result).\n'
  fi
  exit 0
fi

if [[ $pull_only == true ]]; then
  printf 'Desktop settings, VSCodium settings, and Codex skills pulled into the repository; no deployment was run.\n'
  exit 0
fi

printf 'Deploying configuration to /etc/nixos; sudo may request your password.\n'
sudo -v
sudo mkdir -p /etc/nixos
tar -C "$repo_dir" --exclude='./.git' --exclude='./result' -cf - . |
  sudo tar -C /etc/nixos --no-same-owner -xf -
printf 'Configuration copied to /etc/nixos. No rebuild was run.\n'
