{ pkgs, ... }:

let
  # clice is not in nixpkgs; packages/clice wraps upstream's static release.
  clice = pkgs.callPackage ../packages/clice { };

  # Individual grammars + their highlight/injection queries. nvim-treesitter
  # publishes these as standalone runtime plugins, so only the languages we
  # render are pulled in instead of `withAllGrammars`.
  ts = pkgs.vimPlugins.nvim-treesitter.passthru;
  tsPlugin = name: [
    ts.parsers.${name}
    ts.queries.${name}
  ];
  treesitterLanguages = [
    "bash"
    "c"
    "cpp"
    "dart"
    "go"
    "html"
    "json"
    "latex"
    "lua"
    "markdown"
    "nix"
    "python"
    "query"
    "rust"
    "toml"
    "tsx"
    "typescript"
    "typst"
    "vim"
    "vimdoc"
    "yaml"
  ];
  treesitterPlugins = builtins.concatMap tsPlugin treesitterLanguages;

  # Minimal TeX Live for snacks.image's LaTeX math rendering (pdflatex ->
  # standalone -> PDF). Pulling scheme-basic plus the standalone/ams packages
  # keeps this far smaller than a full TeX Live.
  texlive = pkgs.texlive.combine {
    inherit (pkgs.texlive)
      scheme-basic
      standalone
      preview
      varwidth
      xcolor
      amsmath
      amsfonts
      amscls
      mathtools;
  };
in
{
  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;

    # Telescope and the LSP ecosystem call these through Neovim's PATH.
    extraPackages = with pkgs; [
      fd
      ripgrep

      # LSP servers, one per language configured in nvim/lua/config/lsp.lua and
      # nvim/lua/config/lean.lua. Home-manager puts these on Neovim's PATH only,
      # keeping the system profile from collecting language servers it will
      # never run.
      rust-analyzer
      lua-language-server
      nixd
      typescript-language-server
      dart
      gopls
      clice
      # Format-on-save tools used by config/format.lua.
      nixfmt-rfc-style
      stylua
      prettier
      ruff
      gofumpt
      shfmt
      clang-tools
      rustfmt
      typstyle
      taplo

      # Lean 4: lean.nvim shells out to `lean` / `lake serve`.
      lean4

      # Markdown / Typst / LaTeX language servers.
      marksman
      tinymist
      texlab

      # snacks.image math rendering: typst compiles .typ math, pdflatex renders
      # LaTeX math, magick + gs turn the PDFs into inline terminal images.
      typst
      texlive
      imagemagick
      ghostscript
    ];

    plugins = (with pkgs.vimPlugins; [
      tokyonight-nvim
      lualine-nvim
      bufferline-nvim
      nvim-tree-lua
      gitsigns-nvim
      which-key-nvim
      telescope-nvim
      plenary-nvim
      nvim-web-devicons
      indent-blankline-nvim
      # Ships the lsp/<server>.lua defaults that Neovim 0.12's vim.lsp.enable
      # consumes from the runtimepath.
      nvim-lspconfig
      # Fuzzy completion over LSP, path and buffer sources; Tab accepts.
      blink-cmp
      # Auto-close brackets and quotes, step over the closer.
      nvim-autopairs
      # Lean 4: ships the `leanls` LSP config, infoview and abbreviations.
      lean-nvim
      # In-buffer Markdown / Typst renderer (hybrid + splitview).
      markview-nvim
      # Renders LaTeX/Typst math and document images inline via the Kitty
      # graphics protocol (works in Ghostty). Replaces markview's unicode math.
      snacks-nvim
      # Neovide-style cursor smear plus window motion.
      smear-cursor-nvim
      mini-animate
      conform-nvim
    ]) ++ treesitterPlugins;

    extraLuaConfig = builtins.readFile ./nvim/init.lua;
  };

  xdg.configFile = {
    "nvim/lua/config/options.lua".source = ./nvim/lua/config/options.lua;
    "nvim/lua/config/spell.lua".source = ./nvim/lua/config/spell.lua;
    "nvim/lua/config/theme.lua".source = ./nvim/lua/config/theme.lua;
    "nvim/lua/config/animate.lua".source = ./nvim/lua/config/animate.lua;
    "nvim/lua/config/statusline.lua".source = ./nvim/lua/config/statusline.lua;
    "nvim/lua/config/plugins.lua".source = ./nvim/lua/config/plugins.lua;
    "nvim/lua/config/terminal.lua".source = ./nvim/lua/config/terminal.lua;
    "nvim/lua/config/dock.lua".source = ./nvim/lua/config/dock.lua;
    "nvim/lua/config/keymaps.lua".source = ./nvim/lua/config/keymaps.lua;
    "nvim/lua/config/lsp.lua".source = ./nvim/lua/config/lsp.lua;
    "nvim/lua/config/lean.lua".source = ./nvim/lua/config/lean.lua;
    "nvim/lua/config/markview.lua".source = ./nvim/lua/config/markview.lua;
    "nvim/lua/config/snacks.lua".source = ./nvim/lua/config/snacks.lua;
    "nvim/lua/config/completion.lua".source = ./nvim/lua/config/completion.lua;
    "nvim/lua/config/format.lua".source = ./nvim/lua/config/format.lua;
    "nvim/lua/config/treesitter.lua".source = ./nvim/lua/config/treesitter.lua;
    "nvim/lua/config/autopairs.lua".source = ./nvim/lua/config/autopairs.lua;
  };
}
