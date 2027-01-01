# Configuration used for meashgrey

{
  inputs,
  pkgs,
  ...
}:

{
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    ./modules/audio-fix.nix
    ./modules/codex.nix
    ./modules/input-method.nix
    ./modules/test-vm.nix
  ];

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Test the newest kernel available in the locked nixpkgs for ES8336 audio.
  boot.kernelPackages = pkgs.linuxPackages_latest;

  networking.hostName = "nixos"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Nix daemon downloads do not inherit the desktop user's shell environment.
  systemd.services.nix-daemon.environment = {
    http_proxy = "http://127.0.0.1:7897";
    https_proxy = "http://127.0.0.1:7897";
    no_proxy = "127.0.0.1,localhost,::1";
  };

  networking.firewall.allowedTCPPorts = [ 8080 ];
  networking.firewall.allowedUDPPorts = [ 8080 ];

  services.gnome.gnome-keyring.enable = true;

  # Exposes org.freedesktop.UPower.PowerProfiles on the system bus so DMS's
  # Battery widget and power-profile switcher can set power-saver / balanced /
  # performance. Conflicts with TLP and auto-cpufreq (neither is enabled here).
  services.power-profiles-daemon.enable = true;

  # Enable networking
  networking.networkmanager.enable = true;

  # Set your time zone.
  # When it needs to login with American time zone, decomment this
  # time.timeZone = "America/Chicago";
  time.timeZone = "Asia/Shanghai";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  programs.dconf.enable = true;

  # Keep Steam's persistent client data and default game library under /var/lib,
  # outside the user's home directory.
  programs.steam.enable = true;
  # UMU's pressure-vessel tools are generic Linux binaries. Provide the ELF
  # loader and libraries they expect on NixOS.
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      glib
      libXau
      json-glib
      elfutils
    ];
  };
  systemd.tmpfiles.rules = [
    "d /var/lib/steam/ashgrey/Steam 0700 ashgrey users -"
    # Target directory for `record-screen` captures.
    "d /home/ashgrey/Videos/Recordings 0755 ashgrey users -"
  ];

  # Docker for container-based development. Membership in the docker group is
  # root-equivalent on the host, so only the desktop user gets it.
  virtualisation.docker = {
    enable = true;
    enableOnBoot = true;
  };

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  # Install the Qt5 and Qt6 platform plugins used by DMS's qtct themes.
  qt = {
    enable = true;
    platformTheme = "qt5ct";
  };

  # Enable the X11 windowing system.
  # You can disable this if you're only using the Wayland session.
  services.xserver.enable = true;

  # Enable the KDE Plasma Desktop Environment.
  services.displayManager.sddm.enable = false;
  services.desktopManager.plasma6.enable = false;

  # Use Dux Greeter (formerly DMS Greeter) with Niri instead of LightDM.
  services.xserver.displayManager.lightdm.enable = false;
  services.displayManager.dux-greeter = {
    enable = true;
    compositor.name = "niri";
    configHome = "/home/ashgrey";
  };

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound with pipewire.
  # Keep the ES8336 DAC mixer switches enabled across boots.
  hardware.alsa.enablePersistence = true;
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment this
    # jack.enable = true;
  };

  # Enable touchpad support (enabled default in most desktopManager).
  # services.libinput.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users."ashgrey" = {
    isNormalUser = true;
    description = "meashgrey";
    extraGroups = [
      "networkmanager"
      "wheel"
      "docker"
    ];
    packages = with pkgs; [
      kdePackages.kate
      kdePackages.okular
    ];
  };

  # Mail client. Account-specific settings stay in Thunderbird's profile.
  programs.thunderbird.enable = true;

  # Install firefox.
  programs.firefox.enable = true;
  programs.firefox.nativeMessagingHosts.packages = [
    (pkgs.writeTextFile {
      name = "pywalfox-native-messaging-host";
      destination = "/lib/mozilla/native-messaging-hosts/pywalfox.json";
      text = builtins.toJSON {
        name = "pywalfox";
        description = "Pywalfox native messaging host";
        path = "${pkgs.pywalfox-native}/bin/pywalfox";
        type = "stdio";
        allowed_extensions = [ "pywalfox@frewacom.org" ];
      };
    })
  ];

  programs.clash-verge = {
    enable = true;
    package = pkgs.clash-verge-rev;
    serviceMode = true;
    tunMode = true;
    group = "wheel";
  };

  programs.niri.enable = true;
  programs.yazi.enable = true;
  programs.fish.enable = true;

  # OBS Studio. On Wayland/Niri screen capture goes through the PipeWire
  # screencast portal, which Niri provides; wlrobs gives an extra
  # wlroots-native capture source.
  programs.obs-studio = {
    enable = true;
    plugins = with pkgs.obs-studio-plugins; [
      wlrobs
    ];
  };

  # BitTorrent runs as a *user* service instead (see home/transmission.nix):
  # the system module sandboxes the daemon with ProtectHome=read-only and a
  # RootDirectory= chroot, so it cannot download into a project directory.
  # Enabling both would also fight over the RPC and peer ports.
  services.transmission.enable = false;

  programs.dux-shell = {
    enable = true;
    package = inputs.dms.packages.${pkgs.stdenv.hostPlatform.system}.default;
  };

  users.users.ashgrey.shell = pkgs.fish;

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # Mirror websites.
  # `substituters` is already append-merged with the NixOS default
  # (https://cache.nixos.org/), so listing it again here duplicates it.
  nix.settings.substituters = [
    "https://mirrors.tuna.tsinghua.edu.cn/nix-channels/store?priority=10"
  ];

  # Reclaim store space automatically and deduplicate identical files.
  nix.gc = {
    automatic = true;
    dates = "weekly";
    randomizedDelaySec = "45min";
    options = "--delete-older-than 14d";
  };
  nix.settings.auto-optimise-store = true;

  # Bound log and crash-dump growth instead of letting them run unbounded.
  services.journald.settings.Journal = {
    SystemMaxUse = "500M";
    SystemMaxFileSize = "50M";
    MaxRetentionSec = "2week";
  };
  systemd.coredump.settings.Coredump = {
    Storage = "none";
  };

  # Verify btrfs checksums on a schedule; scrub otherwise only ever runs by hand.
  services.btrfs.autoScrub = {
    enable = true;
    interval = "monthly";
  };

  environment.systemPackages = import ./system-packages.nix { inherit inputs pkgs; };

  environment.sessionVariables.TERMINAL = "alacritty";

  # Make the installed cursor theme discoverable to XWayland's Xcursor loader.
  environment.sessionVariables.XCURSOR_PATH = [
    "/run/current-system/sw/share/icons"
    "/usr/share/icons"
    "/usr/share/pixmaps"
  ];

  fonts.packages = with pkgs; [
    cascadia-code
    noto-fonts-color-emoji
    libertinus
    lxgw-wenkai
  ];

  fonts.fontconfig.defaultFonts.emoji = [ "Noto Color Emoji" ];
  fonts.fontconfig.defaultFonts.monospace = [
    "Cascadia Code NF"
    "Cascadia Code"
    "emoji"
  ];

  # Compatibility version for data and defaults from the original installation.
  system.stateVersion = "26.05";
}
