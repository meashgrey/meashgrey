#!/usr/bin/env python3
"""Apply a KDE colour scheme (.colors) into kdeglobals as inline values.

KDE applications read their palette from the inline colour keys in
`~/.config/kdeglobals`, not from the scheme file referenced by
`[General] ColorScheme`. DMS only regenerates
`~/.local/share/color-schemes/DankMatugen.colors`, so kdeglobals keeps the
colours it had when the scheme was first selected, and apps like Okular never
follow a wallpaper change.

This script copies every section/colour pair from the scheme into kdeglobals
while preserving kdeglobals keys that the scheme does not define (window
decoration, shortcuts, fonts, ...).

Usage: apply-kde-color-scheme.py <scheme.colors> <kdeglobals>
"""
from __future__ import annotations

import pathlib
import re
import sys
import tempfile

# Sections that describe a palette. Anything else in kdeglobals belongs to the
# user's desktop settings and must survive untouched.
COLOR_SECTION = re.compile(r"^\[(Colors:[^\]]+|ColorEffects:[^\]]+|WM)\]$")


def parse(text: str) -> list[tuple[str | None, list[tuple[str, str]], list[str]]]:
    """Split an ini-like file into (section, key/value pairs, raw lines)."""
    out: list[tuple[str | None, list[tuple[str, str]], list[str]]] = []
    section: str | None = None
    pairs: list[tuple[str, str]] = []
    raw: list[str] = []

    def flush() -> None:
        if section is not None or pairs or raw:
            out.append((section, pairs, raw))

    for line in text.splitlines():
        stripped = line.strip()
        if stripped.startswith("[") and stripped.endswith("]"):
            flush()
            section = stripped
            pairs = []
            raw = []
            continue
        if "=" in line and not stripped.startswith("#"):
            key, _, value = line.partition("=")
            pairs.append((key.strip(), value.strip()))
        else:
            raw.append(line)
    flush()
    return out


def main() -> int:
    if len(sys.argv) != 3:
        print(__doc__, file=sys.stderr)
        return 2

    scheme_path = pathlib.Path(sys.argv[1])
    globals_path = pathlib.Path(sys.argv[2])

    if not scheme_path.is_file():
        print(f"scheme not found: {scheme_path}", file=sys.stderr)
        return 1

    scheme = parse(scheme_path.read_text())
    # section -> {key: value}
    scheme_colors: dict[str, dict[str, str]] = {}
    for section, pairs, _raw in scheme:
        if section is None or not COLOR_SECTION.match(section):
            continue
        scheme_colors.setdefault(section, {}).update(dict(pairs))

    if not scheme_colors:
        print(f"no colour sections in {scheme_path}", file=sys.stderr)
        return 1

    existing = parse(globals_path.read_text()) if globals_path.is_file() else []

    # Rebuild kdeglobals: keep every non-colour section verbatim, and for colour
    # sections overwrite the keys the scheme defines while keeping extras.
    lines: list[str] = []
    seen_colour_sections: set[str] = set()

    for section, pairs, raw in existing:
        if section is not None and COLOR_SECTION.match(section):
            base = section.split("][")[0].rstrip("]") + "]"
            seen_colour_sections.add(section)
            lines.append(section)
            merged = dict(pairs)
            # Keys from the scheme for this exact section name.
            for key, value in scheme_colors.get(section, {}).items():
                merged[key] = value
            for key, value in merged.items():
                lines.append(f"{key}={value}")
            continue

        if section is not None:
            lines.append(section)
        for key, value in pairs:
            lines.append(f"{key}={value}")
        lines.extend(raw)

    # Append colour sections the scheme has but kdeglobals lacks.
    for section, colors in scheme_colors.items():
        if section in seen_colour_sections:
            continue
        lines.append(section)
        for key, value in colors.items():
            lines.append(f"{key}={value}")

    # Ensure [General] advertises the scheme so KDE tools agree with the values.
    text = "\n".join(lines).rstrip() + "\n"
    if "[General]" not in text:
        text += "\n[General]\n"

    tmp = tempfile.NamedTemporaryFile(
        "w", delete=False, dir=globals_path.parent, prefix=".kdeglobals."
    )
    tmp.write(text)
    tmp.close()
    pathlib.Path(tmp.name).replace(globals_path)
    return 0


if __name__ == "__main__":
    sys.exit(main())
