# The Blender addon bundled with mcp-for-blender (formerly blender-mcp).
# The addon is distributed inside the Python wheel; uvx runs the matching MCP
# server version directly, so only the addon needs to be unpacked here.
#
# To bump: check https://pypi.org/pypi/mcp-for-blender/json for the latest
# version, update version, URL and hash below, and update the pinned version
# in home/blender.nix and home/opencode.nix.
{ lib, stdenvNoCC, fetchurl, unzip }:

let
  version = "2.6.7";
in
stdenvNoCC.mkDerivation {
  pname = "blender-mcp-addon";
  inherit version;

  src = fetchurl {
    url = "https://files.pythonhosted.org/packages/cb/34/05e960f49b8d0aa5cd5511285af826be5517149cbe4b6bc556d575b04bad/mcp_for_blender-${version}-py3-none-any.whl";
    hash = "sha256-nET6Iz+L5enqLKeO8LdFsr0ltfTwdt8hxdpdgDNvgQ4=";
  };

  nativeBuildInputs = [ unzip ];
  dontBuild = true;

  unpackPhase = ''
    runHook preUnpack
    unzip -q "$src" -d source
    runHook postUnpack
  '';
  sourceRoot = "source";

  installPhase = ''
    runHook preInstall
    install -Dm644 blender_mcp/bundled/addon.py $out/share/blender-mcp/addon.py
    runHook postInstall
  '';

  meta = {
    description = "Blender addon for the MCP for Blender server";
    homepage = "https://github.com/ahujasid/blender-mcp";
    license = lib.licenses.gpl3Plus;
    platforms = lib.platforms.all;
  };
}
