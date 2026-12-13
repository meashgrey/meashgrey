#!/usr/bin/env python3
"""Select the generated DMS theme in OpenCode's cli.json without losing settings."""
from pathlib import Path
import json
import sys

path = Path(sys.argv[1])
try:
    data = json.loads(path.read_text()) if path.exists() else {}
except json.JSONDecodeError:
    raise SystemExit(f"Refusing to rewrite invalid JSON: {path}")

if not isinstance(data, dict):
    data = {}

data.setdefault("$schema", "https://opencode.ai/v2/cli.json")
theme = data.get("theme")
if not isinstance(theme, dict):
    theme = {}
theme["name"] = "dms"
theme.setdefault("mode", "system")
data["theme"] = theme

path.parent.mkdir(parents=True, exist_ok=True)
temporary = path.with_name(path.name + ".tmp")
temporary.write_text(json.dumps(data, indent=2) + "\n")
temporary.replace(path)
