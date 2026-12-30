{ hmcl, terracotta, easytier }:
let
  # Terracotta adds port forwards over RPC after starting a CLI-only network.
  # Keep the instance ephemeral and non-deletable, but allow runtime updates.
  roomEasyTier = easytier.overrideAttrs (old: {
    postPatch = (old.postPatch or "") + ''
      substituteInPlace easytier/src/core.rs \
        --replace-fail 'manager.run_network_instance(cfg, ConfigFileControl::STATIC_CONFIG)?;' \
          'let mut control = ConfigFileControl::STATIC_CONFIG;
        control.set_read_only(false);
        manager.run_network_instance(cfg, control)?;'
    '';
  });
in
hmcl.override {
  terracotta = (terracotta.override { easytier = roomEasyTier; }).overrideAttrs (old: {
    # Linux dual-stack wildcard sockets conflict with the separate IPv4
    # listeners. Minecraft connects locally over IPv4. Keep both TCP and UDP.
    postPatch = (old.postPatch or "") + ''
      substituteInPlace src/controller/rooms/scaffolding/room.rs \
        --replace-fail 'SocketAddrV6::new(Ipv6Addr::UNSPECIFIED, local_port, 0, 0).into(),' "" \
        --replace-fail 'const SIZE: usize = 4;' 'const SIZE: usize = 2;' \
        --replace-fail 'Ipv4Addr, Ipv6Addr, SocketAddrV4, SocketAddrV6' 'Ipv4Addr, SocketAddrV4'
    '';
  });
}
