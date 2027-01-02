{ config, pkgs, currentSystemName, ... }:
let
  barFontSizes = {
    thinkpad-p14s = 10;
  };
  barFontSize = barFontSizes.${currentSystemName} or 18;

  applyReplacements =
    file: text: replacements:
    builtins.foldl' (
      acc: r:
      if pkgs.lib.hasInfix r.from acc then
        builtins.replaceStrings [ r.from ] [ r.to ] acc
      else
        throw "${file} no longer contains '${r.from}'; update users/y4suyuki/linux.nix"
    ) text replacements;
in
{
  programs.fish.shellAbbrs = {
    enix = "v ~/gh/y4suyuki/dotfiles/flake.nix";
    rnix = "make -C ~/gh/y4suyuki/dotfiles switch";
  };

  programs.emacs.package = pkgs.emacs-pgtk;
  services.emacs = {
    enable = true;
    client.enable = true;
  };
  systemd.user.sessionVariables = config.home.sessionVariables;
  systemd.user.services.emacs.Service.Environment = [
    "LSP_BRIDGE_PYTHON_COMMAND=${config.home.sessionVariables.LSP_BRIDGE_PYTHON_COMMAND}"
  ];

  programs.ghostty = {
    enable = true;
    enableFishIntegration = true;
  };

  services.mako.enable = true;

  # Syncthing (outbound-only laptop config: zero inbound firewall ports, no LAN broadcasts, no UPnP)
  services.syncthing = {
    enable = true;
    guiAddress = "127.0.0.1:8384";
    overrideDevices = false;
    overrideFolders = false;
    settings.options = {
      localAnnounceEnabled = false;
      natEnabled = false;
      globalAnnounceEnabled = true;
      relaysEnabled = true;
      urAccepted = -1;
    };
  };

  home.packages = with pkgs; [
    (google-chrome.override {
      commandLineArgs = [
        "--enable-wayland-ime"
        "--wayland-text-input-version=3"
      ];
    })
    (discord.override {
      disableUpdates = true;
      commandLineArgs = "--enable-wayland-ime --wayland-text-input-version=3";
    })
    i3status
    antigravity-ide
    antigravity-hub
    antigravity-cli
    pavucontrol
    playerctl
  ];

  xdg.configFile."i3status/config".text =
    applyReplacements "i3status/.config/i3status/config"
      (builtins.readFile ../../i3status/.config/i3status/config)
      [
        {
          from = "colors = true";
          to = ''
            output_format = "i3bar"
                    colors = true'';
        }
      ];

  xdg.configFile."sway/config".text =
    applyReplacements "sway/dot-config/sway/config"
      (builtins.readFile ../../sway/dot-config/sway/config)
      [
        {
          from = "output * bg /usr/share/backgrounds/sway/Sway_Wallpaper_Blue_1920x1080.png fill";
          to = "output * bg #1e1e2e solid_color";
        }
        {
          from = "font pango:monospace 18";
          to = "font pango:monospace ${toString barFontSize}";
        }
        {
          from = ''status_command exec "$HOME/.config/sway/status.sh"'';
          to = "status_command i3status";
        }
      ]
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
