{ lib, pkgs, ... }:

# UCM override for the Huawei NbF-XX (ES8336) speakers.
#
# The stock profile selects the speakers by switching "Speaker Switch" on.
# On this board the speaker amplifier runs on inverted GPIO logic, so that
# switch mutes the speakers: every device activation turns the sound on for a
# moment and then off again.
#
# The speakers are muxed onto the shared headphone output, so that switch has
# to stay on. Patch the Speaker device to open that path and leave the Speaker
# switch off (which keeps the amplifier powered).
#
# The patched tree is handed to PipeWire/WirePlumber through ALSA_CONFIG_UCM2
# instead of replacing the system alsa-ucm-conf, so no other package rebuilds.
let
  es8336Ucm = pkgs.runCommand "alsa-ucm-es8336-speaker" { } ''
    cp -r ${pkgs.alsa-ucm-conf}/share/alsa/ucm2 $out
    chmod -R u+w $out
    ${pkgs.python3}/bin/python3 ${./patch-es8336-ucm.py} \
      $out/Intel/sof-essx8336/HiFi.conf
  '';

  ucmEnv = {
    ALSA_CONFIG_UCM2 = "${es8336Ucm}";
  };
in
{
  # Both the PipeWire daemon and its session manager open the card through UCM.
  systemd.user.services.pipewire.environment = ucmEnv;
  systemd.user.services.pipewire-pulse.environment = ucmEnv;
  systemd.user.services.wireplumber.environment = ucmEnv;
}
