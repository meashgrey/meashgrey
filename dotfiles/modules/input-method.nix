{ inputs, pkgs, ... }:

{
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
}
