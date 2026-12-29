{ ... }: {
  imports = [
    ./common.nix
    ./linux.nix
  ];

  home.stateVersion = "26.05";
}
