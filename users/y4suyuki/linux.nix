{ pkgs, ... }: {
  programs.fish.shellAbbrs = {
    enix = "v ~/gh/y4suyuki/dotfiles/flake.nix";
    rnix = "make -C ~/gh/y4suyuki/dotfiles switch";
  };

  programs.ghostty = {
    enable = true;
    enableFishIntegration = true;
  };

  services.mako.enable = true;

  home.packages = with pkgs; [
    (google-chrome.override {
      commandLineArgs = [
        "--enable-wayland-ime"
        "--wayland-text-input-version=3"
      ];
    })
    i3status
    antigravity-ide
    antigravity-hub
    antigravity-cli
    pavucontrol
    playerctl
  ];

  xdg.configFile."i3status/config".text =
    builtins.replaceStrings
      [ "colors = true" ]
      [ ''
        output_format = "i3bar"
                colors = true'' ]
      (builtins.readFile ../../i3status/.config/i3status/config);

  xdg.configFile."sway/config".text =
    builtins.replaceStrings
      [
        "output * bg /usr/share/backgrounds/sway/Sway_Wallpaper_Blue_1920x1080.png fill"
        "status_command while date +'%Y-%m-%d %X'; do sleep 1; done"
      ]
      [
        "output * bg #1e1e2e solid_color"
        "status_command i3status"
      ]
      (builtins.readFile ../../sway/dot-config/sway/config)
    + ''

      # NixOS laptop overrides
      input "type:touchpad" {
          dwt enabled
          tap enabled
          natural_scroll enabled
      }
    '';
  xdg.configFile."ghostty".source = ../../ghostty/dot-config/ghostty;
}
