{ pkgs, currentSystemName, ... }: {
  home.stateVersion = "26.05";

  programs.fish.enable = true;
  programs.git = {
    enable = true;       # your gitdir includes can move here
    settings = {
      alias = {
        co = "checkout";
	pl = "pull";
	s = "status";
	a = "add";
      };
    };
    includes = [
      {
        condition = "gitdir:~/gh/";
        contents = {
          user = {
            name = "y4suyuki";
            email = "y4suyuki@pm.me";
          };
        };
      }
    ];

  }; 
  programs.direnv.enable = true;
  programs.neovim.enable = true;

  xdg.configFile."sway".source    = ../../sway/dot-config/sway;
  xdg.configFile."ghostty".source = ../../ghostty/dot-config/ghostty;
}
