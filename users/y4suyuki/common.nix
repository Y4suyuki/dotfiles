{ pkgs, ... }:
let
  lspBridgePython = pkgs.python3.withPackages (ps: with ps; [
    epc
    orjson
    sexpdata
    six
    setuptools
    paramiko
    rapidfuzz
    watchdog
    packaging
  ]);
in
{
  programs.home-manager.enable = true;

  programs.agent-skills.enable = true;

  home.sessionVariables = {
    LSP_BRIDGE_PYTHON_COMMAND = "${lspBridgePython}/bin/python3";
  };

  programs.fish = {
    enable = true;

    shellAliases = {
      v = "nvim";
      e = "emacs";
      ec = "emacsclient";
      ls = "eza --icons --git";
      la = "eza -l --icons --git -a";
    };

    shellAbbrs = {
      gs = "git status";
      gd = "git diff";
      ga = "git add";
      gg = "git log --oneline --graph --all --decorate";
      vi = "nvim";
      y = "yazi";
    };

    plugins = [
      {
        name = "done";
        src = pkgs.fishPlugins.done.src;
      }
      {
        name = "bass";
        src = pkgs.fishPlugins.bass.src;
      }
    ];

    interactiveShellInit = ''
      fish_add_path $HOME/.local/bin
      fish_vi_key_bindings
    '';
  };

  programs.starship = {
    enable = true;
    enableFishIntegration = true;
    enableTransience = true;
    settings = builtins.fromTOML (builtins.readFile ../../starship/dot-config/starship.toml);
  };

  programs.fzf = {
    enable = true;
    enableFishIntegration = true;
  };

  programs.zoxide = {
    enable = true;
    enableFishIntegration = true;
  };

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  programs.git = {
    enable = true;
    settings = {
      credential = {
        helper = [
          ""
          "!gh auth git-credential"
        ];
      };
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

  programs.emacs = {
    enable = true;
    extraPackages = epkgs: [
      epkgs.treesit-grammars.with-all-grammars
    ];
  };

  home.file = {
    ".emacs.d/init.el".text = builtins.readFile ../../emacs/dot-emacs.d/init.el;
    ".emacs.d/lsp-langserver".source = ../../emacs/dot-emacs.d/lsp-langserver;
    ".emacs.d/snippets".source = ../../emacs/dot-emacs.d/snippets;
  };

  programs.neovim = {
    enable = true;
    defaultEditor = true;
    plugins = with pkgs.vimPlugins; [
      which-key-nvim
      git-worktree-nvim
      plenary-nvim
      telescope-fzf-native-nvim
      telescope-nvim
      nvim-treesitter.withAllGrammars
      nvim-treesitter-textobjects
      nvim-lspconfig
      luasnip
    ];
    extraPackages = with pkgs; [
      lua-language-server
      typescript-language-server
      ripgrep
      fd
    ];
    initLua = builtins.readFile ../../nvim/dot-config/nvim/init.lua;
  };

  xdg.configFile."nvim/lua".source = ../../nvim/dot-config/nvim/lua;

  home.packages = with pkgs; [
    lspBridgePython
    atool
    eza
    fd
    ffmpeg
    gh
    git-filter-repo
    gitui
    gnupg
    go
    gopls
    htop
    imagemagick
    libuchardet
    mpv
    nmap
    nodejs
    pandoc
    pass
    pnpm
    ripgrep
    rustscan
    stow
    terraform-ls
    tmux
    tree
    typescript-language-server
    uv
    weechat
    yamlfmt
    yazi
    yq
    yt-dlp
    zola
  ];
}
