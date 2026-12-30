#!/usr/bin/env python3
"""Keep OpenCode's Blender MCP entry in sync without losing other settings."""
from pathlib import Path
import json
import sys

path = Path(sys.argv[1])
uvx = sys.argv[2]
package = sys.argv[3]

try:
    data = json.loads(path.read_text()) if path.exists() else {}
except json.JSONDecodeError:
    raise SystemExit(f"Refusing to rewrite invalid JSON: {path}")

if not isinstance(data, dict):
    data = {}

data.setdefault("$schema", "https://opencode.ai/config.json")
mcp = data.get("mcp")
if not isinstance(mcp, dict):
    mcp = data["mcp"] = {}

# V2 keeps servers under mcp.servers and uses `disabled` instead of V1's
# top-level named servers / `enabled`.
servers = mcp.get("servers")
if not isinstance(servers, dict):
    servers = mcp["servers"] = {}

existing = servers.get("blender")
if not isinstance(existing, dict):
    existing = {}

environment = existing.get("environment")
if not isinstance(environment, dict):
    environment = {}
environment.setdefault("BLENDER_HOST", "localhost")
environment.setdefault("BLENDER_PORT", "9876")

servers["blender"] = {
    **existing,
    "type": "local",
    "command": [uvx, "--from", package, "mcp-for-blender"],
    "environment": environment,
    "disabled": False,
    # Pin the classic initialize handshake: mcp-for-blender 2.x still depends
    # on mcp<2 and predates OpenCode's 2026-07-28 protocol probe.
    "protocol": "legacy",
}

path.parent.mkdir(parents=True, exist_ok=True)
temporary = path.with_name(path.name + ".tmp")
temporary.write_text(json.dumps(data, indent=2) + "\n")
temporary.replace(path)
