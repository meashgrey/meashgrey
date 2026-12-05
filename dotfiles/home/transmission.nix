{
  config,
  lib,
  pkgs,
  ...
}:

let
  rpcPort = 9091;
  cfgDir = "${config.xdg.configHome}/transmission-daemon";
in
{
  # A *user* transmission-daemon, not services.transmission.
  #
  # The system-level module runs the daemon as user "transmission" inside a
  # sandbox with ProtectHome=read-only and a RootDirectory= chroot. That daemon
  # cannot read or write anything under $HOME, so it is impossible to download
  # into a project directory (e.g. `btt add` uses $PWD as the download dir).
  # A user service runs as ashgrey and has exactly the access we need.
  #
  # Only one daemon may own the RPC port and the peer port, so
  # services.transmission must stay disabled in configuration.nix.
  systemd.user.services.transmission = {
    Unit = {
      Description = "Transmission BitTorrent daemon (user)";
      # Keep trying if the RPC port is briefly taken during login.
      StartLimitIntervalSec = 0;
    };

    Service = {
      Type = "simple";
      ExecStartPre = "${pkgs.coreutils}/bin/mkdir -p ${cfgDir}";
      # Command-line flags win over settings.json, so the daemon can never
      # silently rewrite the RPC bind address to 0.0.0.0 (which it does when it
      # generates a default settings.json before home-manager's activation
      # script has written ours).
      ExecStart = lib.concatStringsSep " " [
        "${pkgs.transmission_4}/bin/transmission-daemon"
        "--foreground"
        "--config-dir ${cfgDir}"
        "--rpc-bind-address 127.0.0.1"
        "--port ${toString rpcPort}"
        "--allowed 127.0.0.1,::1"
        "--no-auth"
      ];
      Restart = "on-failure";
      RestartSec = 5;
    };

    Install.WantedBy = [ "default.target" ];
  };

  # Written on activation, before the service starts. Peer port is randomised so
  # a second daemon (e.g. a leftover system one) cannot block startup.
  home.activation.transmissionSettings =
    lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      dir=${lib.escapeShellArg cfgDir}
      run mkdir -p "$dir"
      if [ ! -e "$dir/settings.json" ]; then
        run install -m 600 ${
          pkgs.writeText "transmission-settings.json" (
            builtins.toJSON {
              "rpc-bind-address" = "127.0.0.1";
              "rpc-port" = rpcPort;
              "rpc-whitelist-enabled" = true;
              "rpc-whitelist" = [ "127.0.0.1" ];
              "rpc-authentication-required" = false;
              "peer-port-random-on-start" = true;
              "port-forwarding-enabled" = false;
              "download-dir" = "${config.home.homeDirectory}/Downloads";
              "incomplete-dir-enabled" = false;
              "ratio-limit-enabled" = false;
              "speed-limit-down-enabled" = false;
              "speed-limit-up-enabled" = false;
            }
          )
        } "$dir/settings.json"
      fi
    '';

  home.packages = [
    pkgs.transmission_4
  ];
}
