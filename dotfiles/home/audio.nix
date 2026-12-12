# Keep the ES8336 speaker sink from suspending.
#
# The patched UCM profile (modules/audio-ucm-es8336.nix) selects the speakers
# with the combination the amplifier needs (Headphone switch on, Speaker switch
# off). WirePlumber re-runs a device's UCM profile whenever it re-activates that
# device, and an idle ALSA sink is suspended and re-activated, which briefly
# breaks the sound. Keeping the sink awake avoids that re-activation churn and
# the audible gap that comes with it.

{ ... }:

{
  xdg.configFile."wireplumber/wireplumber.conf.d/51-keep-sink-awake.conf".text = ''
    monitor.alsa.rules = [
      {
        matches = [
          { node.name = "~alsa_output.*" }
        ]
        actions = {
          update-props = {
            session.suspend-timeout-seconds = 0
            node.pause-on-idle = false
          }
        }
      }
    ]
  '';
}
