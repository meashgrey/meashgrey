{ config, lib, pkgs, ... }:

let
  blenderMcpAddon = pkgs.callPackage ../packages/blender-mcp-addon { };
  # Blender keeps per-version user config under ~/.config/blender/<major.minor>.
  blenderVersion = lib.versions.majorMinor pkgs.blender.version;
in
{
  # Install the addon as a regular file so Blender can read it and so the
  # addon's own updater is not writing through a Nix store symlink. Enable it
  # once in Blender: Edit -> Preferences -> Add-ons -> "MCP for Blender".
  home.activation.installBlenderMcpAddon = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    addon=${lib.escapeShellArg "${blenderMcpAddon}/share/blender-mcp/addon.py"}
    target=${lib.escapeShellArg "${config.xdg.configHome}/blender/${blenderVersion}/scripts/addons/blender_mcp.py"}
    if ! [ -f "$target" ] || ! ${pkgs.coreutils}/bin/cmp -s "$addon" "$target"; then
      run install -D -m 644 "$addon" "$target"
    fi
  '';
}
