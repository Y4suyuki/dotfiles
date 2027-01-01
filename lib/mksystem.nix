{ nixpkgs, inputs }:
name: { system, user }:

nixpkgs.lib.nixosSystem {
  inherit system;
  modules = [
    { nixpkgs.config.allowUnfree = true; }
    ../machines/${name}.nix
    ../users/${user}/nixos.nix
    inputs.home-manager.nixosModules.home-manager
    {
      home-manager.useGlobalPkgs = true;
      home-manager.useUserPackages = true;
      home-manager.backupFileExtension = "backup";
      home-manager.sharedModules = [
        inputs.skills-catalog.homeManagerModules.default
      ];
      home-manager.users.${user} = import ../users/${user}/home-manager.nix;
      home-manager.extraSpecialArgs = { inherit inputs; currentSystemName = name; };
    }
  ];
  specialArgs = { inherit inputs; currentSystemName = name; currentSystemUser = user; };
}
