{ lib, pkgs, ... }:
let
  audioFix = pkgs.callPackage ../packages/audio-fix { };
in
{
  environment.systemPackages = [ audioFix ];

  # Persistence alone cannot repair a saved state with both DAC paths muted.
  # Apply the known-good switches after ALSA has restored its saved state. The
  # card id symlink appears a little after sound.target, so wait for it inside
  # the script instead of using ConditionPathExists (which was evaluated too
  # early and skipped the whole repair at boot).
  #
  # The saved ALSA state is intentionally not written back: restoring the
  # "Speaker Switch" at boot can flip it, which power-cycles the Huawei
  # HWSP0001 amplifier into its silent default state. The DAC switches this
  # service sets are re-applied on every boot anyway.
  systemd.services.es8336-audio-fix = {
    description = "Restore ES8336 DAC playback paths";
    wantedBy = [ "multi-user.target" ];
    after = [ "sound.target" "alsa-store.service" ];
    serviceConfig.Type = "oneshot";
    script = ''
      for _ in $(seq 1 50); do
        [ -e /proc/asound/sofessx8336 ] && break
        sleep 0.2
      done
      [ -e /proc/asound/sofessx8336 ] || exit 0
      ${lib.getExe audioFix} --hardware-only
    '';
  };

  # Repair codec switches reset by suspend without switching away from a
  # Bluetooth headset or changing the user's volume and microphone settings.
  powerManagement.resumeCommands = ''
    if [ -e /proc/asound/sofessx8336 ]; then
      ${lib.getExe audioFix} --hardware-only
    fi
  '';
}
