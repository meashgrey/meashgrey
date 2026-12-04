{ config, pkgs, ... }:

{
  # Keep user-installed tools and Cargo-installed binaries on PATH.
  home.sessionPath = [ "$HOME/.local/bin" "$HOME/.cargo/bin" ];

  programs.fish = {
    enable = true;
    generateCompletions = true;

    functions.fish_greeting = ''
      set_color cyan
      cat ${./fish/greeting.txt}
      set_color normal
    '';

    functions.nix-profile-delete = ''
      if test (count $argv) -eq 0
        echo "Usage: nix-profile-delete <generation-number> [generation-number ...]"
        return 2
      end

      for generation in $argv
        if not string match -rq '^[0-9]+$' -- "$generation"
          echo "Pass generation numbers from nix-profiles; this function does not accept 'old'." >&2
          return 2
        end
      end

      sudo nix-env --profile /nix/var/nix/profiles/system --delete-generations $argv
    '';

    functions.nix-projects-protect = ''
      set -l script "$HOME/Projects/meashgrey/dotfiles/scripts/protect-project-devshells.sh"
      if not test -x "$script"
        echo "Project GC protection script is missing: $script" >&2
        return 1
      end
      "$script"
    '';

    interactiveShellInit = ''
      fish_add_path --global --path "$HOME/.cargo/bin"
      set -g fish_color_cwd cyan
      set -g fish_color_user cyan
    '';

    shellAbbrs = {
      nr = "sudo nixos-rebuild";
      nrb = "sudo nixos-rebuild build --flake /etc/nixos#nixos";
      nrs = "sudo nixos-rebuild switch --flake /etc/nixos#nixos";

      ".." = "cd ..";
      "..." = "cd ../..";
    };

    shellAliases = {
      ll = "ls -lah";
      la = "ls -A";
      nix-profiles = "sudo nix-env --profile /nix/var/nix/profiles/system --list-generations";
    };

    shellInit = ''
      set -gx HTTP_PROXY "http://127.0.0.1:7897";
      set -gx HTTPS_PROXY "http://127.0.0.1:7897";
    '';
  };

  home.packages = with pkgs; [
    bat
    eza
    fd
    fzf
    ripgrep
    zoxide
    wl-clipboard
  ];

  # Keep tool caches under $XDG_CACHE_HOME instead of littering $HOME.
  # Only variables that relocate *cache* data are set here; install/state
  # directories (~/.cargo/bin, ~/.bun/install, ~/go/bin) stay where upstream
  # expects them.
  #
  # CARGO_HOME is deliberately NOT set: it would also relocate ~/.cargo/bin
  # (on PATH) and ~/.cargo/config.toml. Cargo's registry/git caches are moved
  # by scripts/migrate-caches-to-xdg.sh, which leaves symlinks at the legacy
  # paths, so cargo keeps working without any environment variable.
  home.sessionVariables = {
    GRADLE_USER_HOME = "${config.xdg.cacheHome}/gradle";
    NPM_CONFIG_CACHE = "${config.xdg.cacheHome}/npm";
    PUB_CACHE = "${config.xdg.cacheHome}/pub";
    XMAKE_GLOBALDIR = "${config.xdg.cacheHome}/xmake";
    BUN_INSTALL_CACHE_DIR = "${config.xdg.cacheHome}/bun/cache";
    GOCACHE = "${config.xdg.cacheHome}/go-build";
    GOMODCACHE = "${config.xdg.cacheHome}/go/pkg/mod";
  };
}
