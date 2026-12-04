{ config, lib, ... }:

let
  configDir = "${config.xdg.configHome}/niri";
  fragment = "recording.kdl";
in
{
  # Wf-recorder toggle bind. Managed (not seeded) because it must track the
  # installed `record-screen` command; the rest of the Niri config stays under
  # the user's / DMS's control.
  xdg.configFile."niri/${fragment}".source = ./niri/recording.kdl;

  # Make sure config.kdl includes the managed fragment exactly once, even for
  # an existing config that predates it.
  home.activation.ensureRecordingBindIncluded =
    lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      configFile=${lib.escapeShellArg configDir}/config.kdl
      if [ -f "$configFile" ] && ! grep -Fqx 'include "${fragment}"' "$configFile"; then
        run sed -i '$a include "${fragment}"' "$configFile"
      fi
    '';
}
