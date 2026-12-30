# Keep the output awake to avoid gaps when ALSA resumes playback.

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
