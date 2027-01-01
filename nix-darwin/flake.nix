{
  description = "HERP codex darwin system";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-26.05-darwin";

    darwin = {
      url = "github:nix-darwin/nix-darwin/nix-darwin-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    codex.url = "github:herp-inc-hq/codex/release-26.05";
    home-manager.url = "github:nix-community/home-manager/release-26.05";
    home-manager.inputs.nixpkgs.follows = "codex/nixpkgs";
    hunk = {
      url = "github:modem-dev/hunk";
    };
    skills-catalog.url = "path:../skills";
  };

  outputs = inputs@{ self, nixpkgs, codex, darwin, home-manager, ... }:
  {
    darwinConfigurations."GTPC25021" = darwin.lib.darwinSystem {
      modules = [
        codex.darwinModules.default
        home-manager.darwinModules.home-manager
        {
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          home-manager.extraSpecialArgs = { inherit inputs; };
          home-manager.sharedModules = [
            inputs.hunk.homeManagerModules.default
            inputs.skills-catalog.homeManagerModules.default
          ];
          home-manager.users.y4suyuki = {
            imports = [
              "${self}/home.nix"
              codex.homeModules.default
            ];
            programs.hunk.enable = true;
            home.stateVersion = "26.05";
          };
          home-manager.backupFileExtension = "backup";
        }
        ({ lib, pkgs, ... }: {
          codex.standardPackages.enable = true;

          homebrew = {
            enable = true;
            taps = [
              "FelixKratz/formulae"
            ];

            brews = [
              "cowsay"
              "llama.cpp"
            ];
            casks = [
              "blackhole-2ch"
              "azookey"
            ];
          };
          # enable nix in zsh and bash
          programs.bash.enable = true;
          programs.zsh.enable = true;

          programs.fish.enable = true;

          system.stateVersion = 6;
          system.primaryUser = "y4suyuki";

          nixpkgs.hostPlatform = "aarch64-darwin";

          nixpkgs.config.allowUnfree = true;

          # macOS system defaults
          system.defaults.trackpad.Clicking = true;
          system.defaults.NSGlobalDomain.ApplePressAndHoldEnabled = false;
          system.defaults.NSGlobalDomain.InitialKeyRepeat = 10;
          system.defaults.NSGlobalDomain.KeyRepeat = 1;

          # fonts
          fonts.packages = with pkgs; [
            nerd-fonts.fira-code
            nerd-fonts.droid-sans-mono
            nerd-fonts.hack
            nerd-fonts.symbols-only
          ];

          # guard against macOS update check breakage
          system.activationScripts.checks.text = "";

          users.knownUsers = ["y4suyuki"];
          users.users.y4suyuki = {
            uid = 501;
            shell = pkgs.fish;
            name = "y4suyuki";
            home = "/Users/y4suyuki";
          };
        })
      ];
    };
  };
}
