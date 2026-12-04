#!/usr/bin/env bash
# Screen recording toggle for wlroots/Niri desktops.
#
# First invocation starts a recording; the next invocation stops the running
# one and finalises the file. It is designed to be bound to a single desktop
# shortcut, so the user never has to open a terminal or OBS window.
#
# Usage:
#   record-screen.sh          toggle (start, or stop if already recording)
#   record-screen.sh start    start only (no-op if already recording)
#   record-screen.sh stop     stop only (no-op if not recording)
#   record-screen.sh status   print current state
#
# Environment:
#   RECORD_DIR      where to store recordings (default: $HOME/Videos/Recordings)
#   RECORD_AUDIO    "1" to include the default microphone (default: off)
#   RECORD_FRAMERATE  constant framerate (default: unset = adaptive/damage only)
set -uo pipefail

state_dir=${XDG_RUNTIME_DIR:-/tmp}
state_file="$state_dir/record-screen.state"

# notify <info|warn|error> <title> <details>
notify() {
  local level=$1 title=$2 details=$3
  # DMS owns the notification daemon; infoWith/errorWith take
  # (message, details, command, category).
  if command -v dms >/dev/null 2>&1; then
    case $level in
      error) dms ipc call toast errorWith "$title" "$details" "" "recording" >/dev/null 2>&1 && return 0 ;;
      warn)  dms ipc call toast warnWith  "$title" "$details" "" "recording" >/dev/null 2>&1 && return 0 ;;
      *)     dms ipc call toast infoWith  "$title" "$details" "" "recording" >/dev/null 2>&1 && return 0 ;;
    esac
  fi
  # Fall back to libnotify on desktops without DMS.
  if command -v notify-send >/dev/null 2>&1; then
    local urgency=normal
    [[ $level == error ]] && urgency=critical
    [[ $level == warn ]] && urgency=normal
    notify-send -u "$urgency" "$title" "$details" >/dev/null 2>&1 && return 0
  fi
  printf '%s: %s\n' "$title" "$details" >&2
  return 1
}

notify_info() { notify info "$1" "$2" >/dev/null || true; }
notify_warn() { notify warn "$1" "$2" >/dev/null || true; }
notify_error() { notify error "$1" "$2" >/dev/null || true; }

is_recording() {
  [[ -f $state_file ]] || return 1
  local pid
  pid=$(awk -F= '$1=="pid"{print $2}' "$state_file" 2>/dev/null)
  [[ -n ${pid:-} ]] && kill -0 "$pid" 2>/dev/null
}

current_file() {
  awk -F= '$1=="file"{print $2}' "$state_file" 2>/dev/null
}

human_duration() {
  local s=$1
  if (( s >= 3600 )); then
    printf '%dh%02dm%02ds' $((s/3600)) $((s%3600/60)) $((s%60))
  elif (( s >= 60 )); then
    printf '%dm%02ds' $((s/60)) $((s%60))
  else
    printf '%ds' "$s"
  fi
}

start_recording() {
  if is_recording; then
    local file
    file=$(current_file)
    notify_warn "Already recording" "Press the same shortcut to stop - ${file##*/}"
    return 0
  fi

  # Clear a stale state file left behind by a crash.
  rm -f "$state_file"

  local dir=${RECORD_DIR:-$HOME/Videos/Recordings}
  mkdir -p "$dir" || { notify_error "Cannot create directory" "$dir"; return 1; }

  local name file
  name="$(date +%Y-%m-%d_%H-%M-%S)"
  file="$dir/$name.mp4"

  local -a args=(-f "$file" -y)
  [[ ${RECORD_AUDIO:-0} == 1 ]] && args+=(-a)
  [[ -n ${RECORD_FRAMERATE:-} ]] && args+=(-r "$RECORD_FRAMERATE")

  # Run detached so the shortcut returns immediately. setsid keeps it alive
  # when the launching shell exits.
  setsid wf-recorder "${args[@]}" >/dev/null 2>&1 &
  local pid=$!
  printf 'pid=%s\nfile=%s\nstart=%s\n' "$pid" "$file" "$(date +%s)" > "$state_file"

  # Give wf-recorder a moment to fail fast (e.g. no Wayland socket, bad codec).
  sleep 0.35
  if ! kill -0 "$pid" 2>/dev/null; then
    rm -f "$state_file"
    notify_error "Failed to start recording" "wf-recorder exited; check WAYLAND_DISPLAY"
    return 1
  fi

  local extra=""
  [[ ${RECORD_AUDIO:-0} == 1 ]] && extra=" - with microphone"
  notify_info "Recording started${extra}" "Press again to stop - saving to ${file##*/}"
}

stop_recording() {
  if ! is_recording; then
    rm -f "$state_file"
    notify_warn "Not recording" "Press the shortcut to start recording"
    return 0
  fi

  local pid file start
  pid=$(awk -F= '$1=="pid"{print $2}' "$state_file")
  file=$(current_file)
  start=$(awk -F= '$1=="start"{print $2}' "$state_file")
  start=${start:-$(date +%s)}

  # SIGINT lets wf-recorder flush the container and finalise the mp4.
  kill -INT "$pid" 2>/dev/null

  local waited=0
  while kill -0 "$pid" 2>/dev/null && (( waited < 50 )); do
    sleep 0.1
    waited=$((waited + 1))
  done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM "$pid" 2>/dev/null
    sleep 0.5
    kill -KILL "$pid" 2>/dev/null
    notify_warn "Recording force-stopped" "The file may be incomplete"
  fi

  rm -f "$state_file"

  local duration size
  duration=$(( $(date +%s) - start ))
  if [[ -f $file ]]; then
    size=$(du -h "$file" 2>/dev/null | cut -f1)
    # A zero-byte or missing moov atom usually means the encoder never started.
    if [[ ! -s $file ]]; then
      notify_error "Recording failed" "Empty file: ${file##*/}"
      return 1
    fi
    notify_info "Recording finished" "$(human_duration "$duration") - ${size:-?} - ${file##*/}"
    printf '%s\n' "$file"
  else
    notify_error "Recording file missing" "$file"
    return 1
  fi
}

case "${1:-toggle}" in
  start)  start_recording ;;
  stop)   stop_recording ;;
  toggle)
    if is_recording; then stop_recording; else start_recording; fi
    ;;
  status)
    if is_recording; then
      printf 'recording: %s\n' "$(current_file)"
    else
      printf 'idle\n'
      exit 1
    fi
    ;;
  *) echo "Usage: ${0##*/} [start|stop|toggle|status]" >&2; exit 2 ;;
esac
