{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";
    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    skills-catalog.url = "path:./skills";
  };

  outputs = { nixpkgs, ... }@inputs:
  let
    mkSystem = import ./lib/mksystem.nix { inherit nixpkgs inputs; };
  in {
    nixosConfigurations.thinkpad-p14s = mkSystem "thinkpad-p14s" {
      system = "x86_64-linux";
      user = "y4suyuki";
    };
    # nixosConfigurations.desktop = mkSystem "desktop" {
    #   system = "x86_64-linux";
    #   user = "y4suyuki";
    # };
  };
}
