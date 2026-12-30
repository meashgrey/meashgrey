{ inputs, pkgs }:

with pkgs;
[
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
  (callPackage ./packages/hmcl.nix { })

  # 3D modeling/rendering suite. The MCP for Blender addon is installed into
  # Blender's user config by home/blender.nix.
  blender

  # Godot game engine/editor (standard build).
  godot

  # Terminal BitTorrent client (frontend for the transmission daemon above).
  stig
  # `btt` wraps stig with the RPC endpoint pre-set (stig needs an rcfile).
  (callPackage ./packages/stig-launcher { })

  # Instant messaging.
  telegram-desktop # native C++/Qt6 client with Telegram's own tdlib
  # Tencent's official Linux client (NTQQ, Electron). The nixpkgs package
  # builds with disableAutoUpdate so the version stays Nix-managed instead of
  # silently replacing itself with a store-external binary. nixpkgs pins a
  # build whose download directory Tencent has since removed, so
  # packages/qq overrides the source with the current release.
  (callPackage ./packages/qq { })
  (callPackage ./packages/discord-phoenix { }) # Discord, Rust + GPUI (no Electron)
  (callPackage ./packages/pigma { }) # NetEase Cloud Music, Rust + Ratatui TUI
  (callPackage ./packages/cloudy { }) # NetEase Cloud Music, Go + MyGo GUI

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
  (callPackage ./packages/tuillem { }) # terminal AI chat client (TUI)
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
]
