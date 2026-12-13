{ pkgs, ... }:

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
    ];

    plugins = with pkgs.vimPlugins; [
      tokyonight-nvim
      lualine-nvim
      nvim-tree-lua
      gitsigns-nvim
      which-key-nvim
      telescope-nvim
      plenary-nvim
      nvim-web-devicons
      indent-blankline-nvim
    ];

    extraLuaConfig = builtins.readFile ./nvim/init.lua;
  };

  xdg.configFile = {
    "nvim/lua/config/options.lua".source = ./nvim/lua/config/options.lua;
    "nvim/lua/config/theme.lua".source = ./nvim/lua/config/theme.lua;
    "nvim/lua/config/statusline.lua".source = ./nvim/lua/config/statusline.lua;
    "nvim/lua/config/plugins.lua".source = ./nvim/lua/config/plugins.lua;
    "nvim/lua/config/terminal.lua".source = ./nvim/lua/config/terminal.lua;
    "nvim/lua/config/keymaps.lua".source = ./nvim/lua/config/keymaps.lua;
  };
}
