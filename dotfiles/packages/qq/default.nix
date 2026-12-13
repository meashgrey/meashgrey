# nixpkgs' `qq` pins the 3.2.34 build, whose Tencent download directory
# (the `9ee04bef` build hash) has since been rotated away. The fixed-output
# fetch in that derivation now fails with 404, so override the source with the
# current release.
#
# Tencent publishes the current version, build-hash directory and file names in
# https://cdn-go.cn/qq-web/im.qq.com_new/latest/rainbow/linuxConfig.js. The
# download endpoint rejects unsigned requests (403), so the build signs the base
# URL first via the `UrlSign/GetSign` RPC, exactly as nixpkgs' fetchqq does.
#
# To bump: read the new version / URL from linuxConfig.js, replace both below,
# and recompute the hash with
#   nix hash file --type sha256 --sri <downloaded .deb>
{ pkgs }:

let
  version = "3.2.36-2026-12-02";
  debName = "QQ_3.2.36_261202_amd64_01.deb";
  debUrl = "https://qqdl.gtimg.cn/qqfile/QQNTV2/9.9.38/release/94678ac2/${debName}";
in
pkgs.qq.overrideAttrs (old: {
  inherit version;

  src = pkgs.runCommandLocal debName {
    outputHash = "sha256-opS/qGqhxmBzSgYTAe4/45szSdcHzSf3u68Ms9ZiHsk=";
    outputHashMode = "flat";
    nativeBuildInputs = [
      pkgs.curl
      pkgs.jq
      pkgs.cacert
    ];
  } ''
    signedUrl=$(
      curl -fsS --retry 3 -X POST "https://im.qq.com/http2rpc/gotrpc/noauth/trpc.qqntv2.urlsign.UrlSign/GetSign" \
        -H "Content-Type: application/json" \
        -H 'x-oidb: {"uint32_command":"0x9b8e","uint32_service_type":1}' \
        -d "{\"url\":\"${debUrl}\"}" | jq -er '.data.url'
    )
    curl -fL --retry 3 -o "$out" "$signedUrl"
  '';
})
