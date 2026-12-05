{
  lib,
  writeShellApplication,
  stig,
  transmission_4,
  curl,
  coreutils,
}:

writeShellApplication {
  name = "btt";

  runtimeInputs = [
    stig
    transmission_4
    curl
    coreutils
  ];

  text = builtins.readFile ./btt.sh;

  meta = {
    description = "Terminal BitTorrent client (stig + local transmission daemon)";
    mainProgram = "btt";
    platforms = lib.platforms.linux;
  };
}
