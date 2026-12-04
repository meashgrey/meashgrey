{ ... }:

{
  # wl-clipboard is provided by home/fish.nix's home.packages; keep it there only.

  programs.vim = {
    enable = true;

    settings = {
      number = true;
    };

    extraConfig = ''
      set clipboard=unnamedplus
    '';
  };
}
