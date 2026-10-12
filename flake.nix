{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { nixpkgs, ... }@inputs:
  let
    mkSystem = import ./lib/mksystem.nix { inherit nixpkgs inputs; };
  in {
    nixosConfigurations.laptop  = mkSystem "laptop"  { system = "x86_64-linux"; user = "y4suyuki"; };
    nixosConfigurations.desktop = mkSystem "desktop" { system = "x86_64-linux"; user = "y4suyuki"; };
  };
}
