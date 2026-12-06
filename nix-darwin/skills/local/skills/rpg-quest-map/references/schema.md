# Quest Map Data Model (`quest-map.json`)

This schema decouples **project task data** (from Linear, GitHub Issues, Jira, Markdown, or roadmaps) from the **RPG visual presentation**.

## Top-Level Structure

```json
{
  "project": {
    "name": "My Project — Quest Map",
    "subtitle": "Linear Project P-123 + Roadmap",
    "defaultTheme": "overworld",
    "stats": [
      { "label": "Cleared", "value": "2 / 6", "tone": "success" },
      { "label": "Active", "value": "ENG-42", "tone": "error" }
    ]
  },
  "filters": [
    { "id": "all", "label": "All Quests" },
    { "id": "active", "label": "Active / Todo" },
    { "id": "roadmap", "label": "Roadmap" }
  ],
  "regions": [
    { "id": "starter", "name": "STARTER PLAINS", "x": 24, "y": 462 }
  ],
  "nodes": [
    {
      "id": "ENG-42",
      "rpgName": "Sitemap 404 Dungeon",
      "title": "Fix sitemap 404 URLs",
      "region": "Crawl Valley",
      "status": "active",
      "statusLabel": "In Progress (High)",
      "priority": "High",
      "category": "linear",
      "sprite": "dungeon",
      "x": 345,
      "y": 270,
      "url": "https://linear.app/...",
      "summary": "Short context on why this quest matters.",
      "objectives": [
        "First concrete deliverable",
        "Second concrete deliverable"
      ],
      "note": "Optional unlock condition or strategic hint."
    }
  ],
  "edges": [
    { "from": "ENG-10", "to": "ENG-42", "style": "solid" }
  ]
}
```

## Field Reference

### `project` (required)
- `name` (string): Map title shown in the top HUD.
- `subtitle` (string, optional): Secondary line (e.g. tracker project ID + controls hint).
- `defaultTheme` (string, optional): `"overworld"` (default) or `"dungeon"`. Users can also toggle themes live in the UI.
- `stats` (array, optional): Up to 4 HUD badges `{ label, value, tone }` where `tone` is `"neutral" | "success" | "warning" | "error"`.

### `nodes` (required, non-empty array)
Each node represents one task, issue, or milestone:
- `id` (string, required): Issue identifier (e.g. `Y4S-106`, `#42`, `SEO-1`).
- `rpgName` (string, required): Memorable RPG landmark name (2–4 words, e.g. `"Deploy Forge"`, `"Auth Crypt"`).
- `title` (string, required): Actual human-readable task title.
- `region` (string, optional): Area/epic name (e.g. `"Auth Wing"`, `"Crawl Valley"`).
- `status` (string, required): One of:
  - `"done"` (green cleared ring)
  - `"active"` (pulsing red ring + bouncing `!` quest marker; hero starts here by default)
  - `"todo"` (amber ring)
  - `"roadmap"` (sky-blue ring for planned/unfiled work)
  - `"milestone"` (violet ring for future gated unlocks)
- `statusLabel` (string, optional): Display text for the badge (defaults to capitalized `status`).
- `priority` (string, optional): e.g. `"Urgent"`, `"High"`, `"Medium"`, `"Low"`, `"Future"`.
- `category` (string, optional): Used for filtering (e.g. `"linear"`, `"github"`, `"roadmap"`).
- `sprite` (string, optional): Pixel-art landmark icon. Supported values:
  - `"castle"`, `"tower"`, `"dungeon"`, `"forge"`, `"shrine"`, `"watchtower"`, `"bridge"`, `"citadel"`, `"spire"`, `"locked"`, `"port"`, `"boss"`, `"chest"`
  - If omitted, `render_map.py` picks a sensible sprite from `status`.
- `x`, `y` (number, optional): Coordinates on the `768 x 480` canvas (`x` in `70..700`, `y` in `80..420`). If omitted, `render_map.py` auto-layouts nodes left-to-right by progression (`done` → `todo` → `active` → `roadmap` → `milestone`).
- `url` (string | null, optional): Deep link to Linear / GitHub / Jira issue.
- `summary` (string, optional): 1–2 sentence description.
- `objectives` (string[], optional): Checklist items for the inspector panel.
- `note` (string, optional): Unlock criteria, blocker, or strategic callout.

### `edges` (optional)
- `{ "from": "<node.id>", "to": "<node.id>", "style": "solid" | "dashed" }`
- Use `"solid"` for established progression / dependencies and `"dashed"` for planned roadmap routes.

### `filters` (optional)
- Custom filter buttons. If omitted, the renderer auto-generates filters (`All`, `Active / Todo`, `Cleared`, plus one per distinct `category`).
