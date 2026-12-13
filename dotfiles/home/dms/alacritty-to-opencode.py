#!/usr/bin/env python3
"""Translate DMS's Alacritty theme into an OpenCode TUI theme.

The V1 theme shape is used deliberately: OpenCode 2.x still accepts it, and it
is much smaller than the full V2 token tree. All background surfaces are
"transparent" so the terminal wallpaper shows through.
"""
from pathlib import Path
import json
import sys
import tomllib

source = Path(sys.argv[1])
target = Path(sys.argv[2])

if not source.is_file():
    raise SystemExit(0)

with source.open("rb") as handle:
    data = tomllib.load(handle)

colors = data.get("colors", {})


def color(section: str, key: str, fallback: str) -> str:
    return colors.get(section, {}).get(key, fallback)


background = color("primary", "background", "#0b0d17")
foreground = color("primary", "foreground", "#d7e0ff")
accent = color("cursor", "cursor", "#b4c5ff")
muted = color("bright", "black", "#7f8bb5")
red = color("normal", "red", "#ff7a93")
green = color("normal", "green", "#9ece6a")
yellow = color("normal", "yellow", "#ffb86c")
blue = color("normal", "blue", "#82aaff")
magenta = color("bright", "magenta", "#c099ff")
cyan = color("normal", "cyan", "#7dd3fc")


def both(value: str) -> dict[str, str]:
    return {"dark": value, "light": value}


def transparent() -> dict[str, str]:
    return {"dark": "transparent", "light": "transparent"}


theme = {
    "$schema": "https://opencode.ai/theme.json",
    "defs": {},
    "theme": {
        "primary": both(accent),
        "secondary": both(magenta),
        "accent": both(cyan),
        "error": both(red),
        "warning": both(yellow),
        "success": both(green),
        "info": both(cyan),
        "text": both(foreground),
        "textMuted": both(muted),
        "selectedListItemText": both(background),
        # Full see-through: let the terminal/wallpaper provide the surface.
        "background": transparent(),
        "backgroundPanel": transparent(),
        "backgroundElement": transparent(),
        "backgroundMenu": transparent(),
        "border": both(accent),
        "borderActive": both(accent),
        "borderSubtle": both(muted),
        "diffAdded": both(green),
        "diffRemoved": both(red),
        "diffContext": both(muted),
        "diffHunkHeader": both(cyan),
        "diffHighlightAdded": both(green),
        "diffHighlightRemoved": both(red),
        "diffAddedBg": transparent(),
        "diffRemovedBg": transparent(),
        "diffContextBg": transparent(),
        "diffLineNumber": both(muted),
        "diffAddedLineNumberBg": transparent(),
        "diffRemovedLineNumberBg": transparent(),
        "markdownText": both(foreground),
        "markdownHeading": both(accent),
        "markdownLink": both(blue),
        "markdownLinkText": both(cyan),
        "markdownCode": both(green),
        "markdownBlockQuote": both(yellow),
        "markdownEmph": both(yellow),
        "markdownStrong": both(accent),
        "markdownHorizontalRule": both(muted),
        "markdownListItem": both(blue),
        "markdownListEnumeration": both(cyan),
        "markdownImage": both(blue),
        "markdownImageText": both(cyan),
        "markdownCodeBlock": both(foreground),
        "syntaxComment": both(muted),
        "syntaxKeyword": both(accent),
        "syntaxFunction": both(cyan),
        "syntaxVariable": both(red),
        "syntaxString": both(green),
        "syntaxNumber": both(yellow),
        "syntaxType": both(magenta),
        "syntaxOperator": both(cyan),
        "syntaxPunctuation": both(foreground),
    },
}

target.parent.mkdir(parents=True, exist_ok=True)
temporary = target.with_name(target.name + ".tmp")
temporary.write_text(json.dumps(theme, indent=2) + "\n")
temporary.replace(target)
