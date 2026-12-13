# Configuration used for meashgrey

{ inputs, lib, config, pkgs, ... }:

{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      ./modules/audio-fix.nix
      ./modules/audio-ucm-es8336.nix
      ./modules/test-vm.nix
    ];

  # home-manager is wired up in flake.nix (it also passes extraSpecialArgs).

  # NUR comes from the pinned flake input via nixpkgs.overlays (see flake.nix).
  # Do not re-import it here with builtins.fetchTarball: that would be unpinned,
  # would hit the network during evaluation, and nothing consumes `pkgs.nur`.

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

  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";

    fcitx5 = {
      addons = with pkgs; [
        qt6Packages.fcitx5-chinese-addons
        fcitx5-mozc
        fcitx5-rime
        fcitx5-gtk
        (inputs.wetypex.packages.${pkgs.stdenv.hostPlatform.system}.fcitx5-wetypex.override {
          enableWeTypeTheme = false;
        })
      ];
      settings.inputMethod = {
        GroupOrder."0" = "Default";

        "Groups/0" = {
          Name = "Default";
          "Default Layout" = "us";
          DefaultIM = "msime";
        };

        "Groups/0/Items/0".Name = "keyboard-us";
        "Groups/0/Items/1".Name = "msime";
        "Groups/0/Items/2".Name = "pinyin";
        "Groups/0/Items/3".Name = "rime";
        "Groups/0/Items/4".Name = "mozc";
      };
    };
  };

  programs.msime.enable = true;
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
    extraGroups = [ "networkmanager" "wheel" "docker" ];
    packages = with pkgs; [
      kdePackages.kate
      kdePackages.okular
    ];
  };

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

  # System defaults; Codex can write user preferences to ~/.codex/config.toml.
  environment.etc."codex/config.toml".source =
    (pkgs.formats.toml { }).generate "codex-config.toml" {
      approval_policy = "on-request";
      sandbox_mode = "workspace-write";
      sandbox_workspace_write.network_access = false;
      tui.status_line = [ "git-branch" "five-hour-limit" "weekly-limit" ];
    };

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

  # List packages installed in system profile.
  # You can use https://search.nixos.org/ to find more packages (and options).
  environment.systemPackages = with pkgs; [
    (import ./home/dms/bibata-cursors.nix { inherit pkgs; })
    (callPackage ./packages/steam-tui { })
    inputs.ferref.packages.${pkgs.stdenv.hostPlatform.system}.default
    wget
    appimage-run
    codex
    vscodium
    # WeChat used to be wrapped with XCURSOR_SIZE=22 to work around its
    # oversized cursor. The real cause was a missing physical cursor size in
    # the Bibata themes (see home/dms/bibata-cursors.nix), so it now inherits
    # the normal size like every other app.
    wechat
    adw-gtk3
    # GTK currently selects breeze; make the theme available to DMS as well.
    kdePackages.breeze-icons

    # Screen recording: `record-screen` toggles wf-recorder start/stop.
    # Bound to Super+Shift+O in home/niri; recordings go to ~/Videos/Recordings.
    (callPackage ./packages/record-screen { })
    wf-recorder

    # Video player. mpv is also set as the default handler for video MIME
    # types in home.nix.
    mpv

    # Minecraft launcher. HMCL manages versions, mod loaders and modpacks
    # itself, downloading them at runtime into ~/.hmcl; NixOS only provides the
    # launcher and its Java/GL/X11/Wayland runtime. Steam is enabled above, so
    # 32-bit graphics support is already in place for the game itself.
    hmcl

    # Terminal BitTorrent client (frontend for the transmission daemon above).
    stig
    # `btt` wraps stig with the RPC endpoint pre-set (stig needs an rcfile).
    (callPackage ./packages/stig-launcher { })

    # Instant messaging.
    telegram-desktop                 # native C++/Qt6 client with Telegram's own tdlib
    # Tencent's official Linux client (NTQQ, Electron). The nixpkgs package
    # builds with disableAutoUpdate so the version stays Nix-managed instead of
    # silently replacing itself with a store-external binary. nixpkgs pins a
    # build whose download directory Tencent has since removed, so
    # packages/qq overrides the source with the current release.
    (callPackage ./packages/qq { })
    (callPackage ./packages/discord-phoenix { })  # Discord, Rust + GPUI (no Electron)
    (callPackage ./packages/pigma { })         # NetEase Cloud Music, Rust + Ratatui TUI
    (callPackage ./packages/cloudy { })        # NetEase Cloud Music, Go + MyGo GUI

    # Resumable multi-connection HTTP/FTP downloader.
    axel

    # shell tools
    # alacritty / kitty / fzf / zoxide / wl-clipboard come from home-manager
    # (programs.alacritty, programs.kitty, home/fish.nix), so they are not
    # listed here - two copies on PATH is exactly how `which` and version
    # skew start lying. `vim` stays system-wide for root/emergency edits.
    nushell
    vim
    # Niri uses this to provide X11 compatibility for Steam and other XWayland apps.
    xwayland-satellite
    tmux
    dust
    bottom
    btop
    # Inspect which gc-roots occupy the nix store; `dot` renders its output.
    nix-du
    graphviz
    navi
    doxx
    fastfetch
    onefetch
    lazygit

    # Long-lived development tools
    opencode
    bun
    nodejs_22
    wrangler
    (callPackage ./packages/wordcraft { })
    (callPackage ./packages/tuillem { })      # terminal AI chat client (TUI)
    python3
    uv
    touying
    gcc
    rustc
    cargo
    go
    typst
    poppler-utils

    # Android phone debugging over USB. `android-tools` provides adb/fastboot;
    # `scrcpy` mirrors and controls the device screen. Device access needs no
    # extra udev rules or groups: systemd's built-in 70-uaccess.rules already
    # tags Android ADB/fastboot interfaces for the logged-in user.
    android-tools
    scrcpy
  ];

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

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "26.05"; # Did you read the comment?

}
