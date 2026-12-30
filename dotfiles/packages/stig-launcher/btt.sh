# shellcheck shell=bash
# Launch stig against the local transmission-daemon.
#
# stig only accepts imperative commands via --rcfile (positional commands are
# rejected as "Unknown command"), so this wrapper generates a throwaway rcfile
# that points stig at the daemon and opens the TUI.
#
# `btt add <target>` is intercepted for two reasons:
#
#  * transmission's own http(s) URL fetching stalls on this machine: the daemon
#    blocks before opening any outbound connection under the Clash TUN device,
#    while curl reaches the same host in ~1.5s. So the .torrent is fetched with
#    curl and handed over as a local file.
#  * torrents are added paused with --download-dir set to the *current working
#    directory*, so files land where you invoked the command.
#
# Examples:
#   btt                                     # open the TUI
#   btt add https://nyaa.si/download/1.torrent
#   btt add magnet:?xt=urn:btih:...         # magnet has no URL to fetch
#   btt -h add                              # stig's own help
#
# writeShellApplication wraps this file with a shebang and `set -euo pipefail`.

rc=$(mktemp --tmpdir stig-rc.XXXXXX)
trap 'rm -f "$rc" "${torrent_tmp:-}"' EXIT

# Transmission RPC endpoint, configured by the user service.
rpc=127.0.0.1:9091
cat > "$rc" <<EOF
set connect.host 127.0.0.1
set connect.port 9091
EOF

# `btt add <target>`: add paused into the current directory.
if [[ ${1:-} == add ]]; then
  target=${2:-}
  if [[ -z $target ]]; then
    printf 'usage: btt add <torrent-url|magnet|file>\n' >&2
    exit 2
  fi

  dir=$(pwd)

  case $target in
    http://*|https://*)
      torrent_tmp=$(mktemp --tmpdir btt-add.XXXXXX.torrent)
      printf 'fetching %s\n' "$target"
      if ! curl -fsSL --max-time 60 -o "$torrent_tmp" "$target"; then
        printf 'error: could not download the torrent from %s\n' "$target" >&2
        exit 1
      fi
      # A .torrent is a bencoded dict, so it must start with 'd'.
      if [[ $(head -c 1 "$torrent_tmp") != d ]]; then
        printf 'error: %s did not return a .torrent file\n' "$target" >&2
        exit 1
      fi
      transmission-remote "$rpc" --start-paused --download-dir "$dir" \
        --add "$torrent_tmp" >/dev/null
      ;;
    *)
      # Local file or magnet URI; transmission handles both directly.
      transmission-remote "$rpc" --start-paused --download-dir "$dir" \
        --add "$target" >/dev/null
      ;;
  esac

  printf 'added (paused): %s\n' "$target"
  printf 'download dir  : %s\n' "$dir"
  printf 'resume with   : transmission-remote -t all --start\n'
  exit 0
fi

exec stig --rcfile "$rc" "$@"
