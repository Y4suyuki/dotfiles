---
name: rpg-quest-map
description: >-
  Turn project tasks, Linear issues, GitHub issues, or roadmaps into an interactive
  pixel-art RPG overworld or dungeon map HTML file. Use when the user asks to
  visualize tasks, Linear IDs, sprint backlogs, or project roadmaps as an RPG map
  with sprites, or wants a human-friendly visual overview of project quests.
---

# RPG Quest Map

Visualizes any project's tasks and roadmap as a self-contained, interactive pixel-art RPG map (supporting both **Overworld** and **Dungeon** themes).

The architecture cleanly separates:
1. **Data model (`quest-map.json`)** — source-agnostic task/quest graph (nodes, edges, regions, stats).
2. **Presentation (`templates/rpg-map.html`)** — zero-dependency HTML5 Canvas pixel-art renderer with animated sprites, click/keyboard hero navigation, filters, and deep links.

## Workflow

### 1. Gather Project Tasks
Collect tasks from whatever source the project uses:
- **Linear** (via Linear MCP `list_issues` / `list_projects`)
- **GitHub Issues / Projects** (via `gh issue list`)
- **Local files** (`TODO.md`, `ROADMAP.md`, docs, or conversation context)

### 2. Build the Data Model (`quest-map.json`)
Translate the tasks into a JSON file following [references/schema.md](./references/schema.md) (see [examples/sample-quest-map.json](./examples/sample-quest-map.json) for a working example).

Key mapping tips:
- Give every cryptic issue ID (e.g. `Y4S-106`, `ENG-42`) a memorable 2–4 word `rpgName` (e.g. `"Sitemap 404 Dungeon"`, `"Auth Crypt"`).
- Map task states to `status`: `"done"`, `"active"`, `"todo"`, `"roadmap"`, or `"milestone"`.
- Pick matching pixel sprites (`castle`, `tower`, `dungeon`, `forge`, `shrine`, `watchtower`, `bridge`, `citadel`, `spire`, `locked`, `port`, `boss`, `chest`) or omit `sprite` to auto-assign by status.
- Connect dependencies/progression with `edges` (`"solid"` for active/completed paths, `"dashed"` for planned roadmap routes).
- Coordinates (`x`, `y` on `768x480`) are optional—omit them to let `render_map.py` auto-layout nodes left-to-right by progression.

### 3. Render the Standalone HTML Map
Run the zero-dependency renderer script [scripts/render_map.py](./scripts/render_map.py) located inside this skill directory (resolve the path relative to this `SKILL.md`, e.g. `~/.claude/skills/rpg-quest-map/scripts/render_map.py`, `~/.cursor/skills/rpg-quest-map/scripts/render_map.py`, or `~/.agents/skills/rpg-quest-map/scripts/render_map.py`):

```bash
python3 <skill-dir>/scripts/render_map.py \
  --input path/to/quest-map.json \
  --output path/to/quest-map.html \
  --theme overworld   # or dungeon
```

- Keep `quest-map.json` alongside the output (or in the repo's `docs/` folder) so the map can be refreshed later without rebuilding the HTML from scratch.
- When running inside Antigravity, you can also copy/write the rendered `.html` to the conversation's artifact directory as a user-facing standalone artifact so the user can interact with it directly in the side pane.

### 4. Validate
Verify that:
- `render_map.py` exits with code `0` and produces a non-empty `.html` file.
- Every active/backlog issue ID appears with its `rpgName`, status, and deep link (`url`) when available.
