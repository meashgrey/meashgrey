{ pkgs, ... }:

{
  # System defaults; Codex can write user preferences to ~/.codex/config.toml.
  environment.etc."codex/config.toml".source = (pkgs.formats.toml { }).generate "codex-config.toml" {
    approval_policy = "on-request";
    sandbox_mode = "workspace-write";
    sandbox_workspace_write.network_access = false;
    tui.status_line = [
      "git-branch"
      "five-hour-limit"
      "weekly-limit"
    ];
    mcp_servers.blender = {
      command = "${pkgs.uv}/bin/uvx";
      args = [
        "--from"
        "mcp-for-blender==2.6.7"
        "mcp-for-blender"
      ];
      env = {
        BLENDER_HOST = "localhost";
        BLENDER_PORT = "9876";
      };
    };
  };
}
