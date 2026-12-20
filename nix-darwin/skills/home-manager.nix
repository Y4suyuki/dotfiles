{ cosense-cli, i-have-adhd, cursor-plugins }:
{
  programs.agent-skills = {
    sources.pstack = {
      path = cursor-plugins;
      subdir = "pstack/skills";
      filter.maxDepth = 1;
    };

    sources.cosense-cli = {
      path = cosense-cli;
      subdir = "skills";
      filter.maxDepth = 1;
    };

    sources.i-have-adhd = {
      path = i-have-adhd;
      subdir = "skills";
      filter.maxDepth = 1;
    };

    sources.local = {
      path = ./local;
      subdir = "skills";
      filter.maxDepth = 1;
    };

    skills.enable = [
      "cosense"
      "cross-team-pm"
      "daily-report"
      "feature-video"
      "i-have-adhd"
      "pr-brief"
      "rpg-quest-map"
      "y4suyuki-mode"
    ];

    skills.enableAll = [ "pstack" ];

    # `symlink-tree` uses rsync --delete and would take over ~/.cursor/skills.
    # `link` only adds the selected skill via home.file, so existing skills stay.
    targets.cursor = {
      enable = true;
      dest = ".cursor/skills";
      structure = "link";
    };

    targets.claude = {
      enable = true;
      dest = ".claude/skills";
      structure = "link";
    };

    targets.antigravity = {
      enable = true;
      dest = ".gemini/config/skills";
      structure = "link";
    };
  };

  # pstack skills use Cursor tool names. Claude Code maps them with this
  # adapter, which lives outside pstack/skills and so is not a skill.
  home.file.".claude/pstack-docs".source = "${cursor-plugins}/pstack/docs";
}
