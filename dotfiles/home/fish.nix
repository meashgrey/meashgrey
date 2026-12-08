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

    # Enter a project's dev shell without retyping a long `nix develop --profile` command.
    # Profiles live beside the ones protected by nix-projects-protect so both agree on one path.
    functions.dev = ''
      set -l root $HOME/Projects
      if set -q PROJECTS_DIR; and test -n "$PROJECTS_DIR"
        set root $PROJECTS_DIR
      end
      set -l project
      set -l first $argv[1]

      if test "$first" = -h; or test "$first" = --help
        echo "usage: dev [project] [command...]"
        echo ""
        echo "  dev                 enter the dev shell of the project above the current directory"
        echo "  dev <project>       enter <project> under $HOME/Projects (or a path to a flake)"
        echo "  dev <project> <cmd> run <cmd> inside that dev shell, e.g. dev pawingo just build"
        echo "  dev <cmd>           run <cmd> in the current project's dev shell"
        echo "  dev --list          list projects that expose a default devShell"
        return 0
      end

      if test "$first" = -l; or test "$first" = --list
        for flake in $root/*/flake.nix $root/*/*/flake.nix
          test -f $flake; or continue
          if grep -qs devShells -- $flake
            echo (string replace -- "$root/" "" (path dirname -- $flake))
          end
        end
        return 0
      end

      # A leading flag or `--` means "run this command in the project above the current directory".
      set -l command_first 0
      if test -z "$first"; or string match -q -- '-*' $first
        set command_first 1
        set -l rest $argv
        if test "$first" = --
          set rest $argv[2..-1]
        end
        set -l dir $PWD
        while test "$dir" != /
          if test -f "$dir/flake.nix"
            set project $dir
            break
          end
          set dir (path dirname -- $dir)
        end
        set argv $rest
      else if test -n "$first"; and not test -f "$first/flake.nix"; and not test -f "$root/$first/flake.nix"; and not test -d "$root/$first"; and type -q $first
        # `dev just run` from inside a project: the first word is a command, not a project name.
        set command_first 1
        set -l dir $PWD
        while test "$dir" != /
          if test -f "$dir/flake.nix"
            set project $dir
            break
          end
          set dir (path dirname -- $dir)
        end
      else
        set argv $argv[2..-1]
        if test -f "$first/flake.nix"
          set project (path resolve -- $first)
        else if test -f "$root/$first/flake.nix"
          set project "$root/$first"
        else
          for candidate in $root/*/$first
            if test -f "$candidate/flake.nix"
              set project $candidate
              break
            end
          end
        end
      end

      if test -z "$project"
        if test "$command_first" -eq 1
          echo "dev: no flake.nix above the current directory" >&2
        else
          echo "dev: no flake.nix for '$first' under $root" >&2
        end
        return 2
      end
      if not grep -qs devShells -- "$project/flake.nix"
        echo "dev: $project has no devShells output" >&2
        return 2
      end

      set -l relative (string replace -- "$root/" "" $project)
      set -l slug (string replace -a -- / -- $relative)
      set -l state $HOME/.local/state
      if set -q XDG_STATE_HOME; and test -n "$XDG_STATE_HOME"
        set state $XDG_STATE_HOME
      end
      set -l profile $state/nix/project-devshells/$slug
      mkdir -p (path dirname -- $profile)

      # Entering a shell should start at the project root, but a command run from a subdirectory
      # keeps its relative paths, so only switch when the current directory is outside the project.
      set -l origin $PWD
      if not string match -q -- "$project/*" $PWD
        cd $project; or return 2
      end
      if test (count $argv) -gt 0
        # nix develop accepts the command as `-c cmd args...`; a leading flag after -c would be
        # parsed as an option, so separate it explicitly. The flake is named so a subdirectory
        # does not trigger an upward search.
        nix develop $project --profile $profile -c -- $argv
      else
        nix develop $project --profile $profile
      end
      set -l code $status
      cd $origin
      # Each environment change leaves a numbered generation; keep only the current one.
      nix profile wipe-history --profile $profile >/dev/null 2>&1
      return $code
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
