#!/bin/sh
set -e

script_dir=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
cd "$script_dir" || exit 1

files="
  resume-frontend-zh
  resume-frontend-en
"
echo "Generating..."

for f in $files; do
  case "$f" in
    *-zh) base="${f%-zh}" ;;
    *-en) base="${f%-en}" ;;
    *) base="$f" ;;
  esac

  {
    echo "#import \"./${base}.typ\": *"
    echo "#show: cv"
  } > "$f.typ"

  case "$f" in
    *-zh) echo "#run-i18n(Chinese)" >> "$f.typ" ;;
    *-en) echo "#run-i18n(English)" >> "$f.typ" ;;
  esac

  echo "Building $f.typ"
  compile_status=0
  typst compile "$f.typ" || compile_status=$?
  rm "$f.typ"
  if [ "$compile_status" -ne 0 ]; then
    exit "$compile_status"
  fi
done
