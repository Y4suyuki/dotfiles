#!/usr/bin/env python3
"""Compile a portable quest-map.json data model into a standalone RPG HTML map."""

from __future__ import annotations

import argparse
import html
import json
from collections import defaultdict
from pathlib import Path

SKILL_ROOT = Path(__file__).resolve().parent.parent
TEMPLATE_PATH = SKILL_ROOT / "templates" / "rpg-map.html"

DEFAULT_SPRITE_BY_STATUS = {
    "done": "castle",
    "active": "dungeon",
    "todo": "forge",
    "roadmap": "citadel",
    "milestone": "locked",
}

STATUS_COLUMN = {
    "done": 0,
    "todo": 1,
    "active": 2,
    "roadmap": 3,
    "milestone": 4,
}


def auto_layout(nodes: list[dict]) -> None:
    """Assign (x, y) coordinates to any node missing them, grouped left-to-right by status."""
    missing = [n for n in nodes if "x" not in n or "y" not in n or n["x"] is None or n["y"] is None]
    if not missing:
        return

    buckets: dict[int, list[dict]] = defaultdict(list)
    for n in missing:
        col = STATUS_COLUMN.get(n.get("status", "todo"), 2)
        buckets[col].append(n)

    cols = sorted(buckets.keys())
    num_cols = max(len(cols), 1)
    x_min, x_max = 110, 660
    y_min, y_max = 115, 395

    for idx, col in enumerate(cols):
        group = buckets[col]
        x = x_min if num_cols == 1 else int(x_min + (x_max - x_min) * (idx / (num_cols - 1)))
        count = len(group)
        for j, node in enumerate(group):
            y = int((y_min + y_max) / 2) if count == 1 else int(y_min + (y_max - y_min) * (j / (count - 1)))
            # Slight horizontal stagger for readability when columns are dense
            stagger = 22 if (j % 2 == 1 and count > 2) else 0
            node["x"] = min(695, x + stagger)
            node["y"] = y


def normalize_data(data: dict, theme_override: str | None = None) -> dict:
    if not isinstance(data, dict):
        raise ValueError("Root JSON must be an object.")
    nodes = data.get("nodes")
    if not isinstance(nodes, list) or not nodes:
        raise ValueError("JSON must contain a non-empty 'nodes' array.")

    project = data.setdefault("project", {})
    project.setdefault("name", "Project Quest Map")
    project.setdefault("subtitle", "Click any landmark or use Arrow keys / WASD")
    if theme_override:
        project["defaultTheme"] = theme_override
    else:
        project.setdefault("defaultTheme", "overworld")

    for i, node in enumerate(nodes):
        if "id" not in node or "title" not in node:
            raise ValueError(f"Node at index {i} must include 'id' and 'title'.")
        status = node.get("status", "todo")
        node["status"] = status
        node.setdefault("rpgName", node["title"][:22])
        node.setdefault("statusLabel", status.capitalize())
        node.setdefault("sprite", DEFAULT_SPRITE_BY_STATUS.get(status, "castle"))
        node.setdefault("objectives", [])

    auto_layout(nodes)
    data.setdefault("edges", [])
    data.setdefault("regions", [])
    return data


def render(input_path: Path, output_path: Path, theme: str | None = None) -> None:
    raw = json.loads(input_path.read_text(encoding="utf-8"))
    data = normalize_data(raw, theme_override=theme)
    template = TEMPLATE_PATH.read_text(encoding="utf-8")

    # Escape '</' so injected JSON can never prematurely close <script>
    json_payload = json.dumps(data, ensure_ascii=False).replace("</", "<\\/")
    page_title = html.escape(data["project"]["name"])

    rendered = template.replace("__PAGE_TITLE__", page_title).replace(
        "/*__QUEST_MAP_DATA__*/{}", json_payload
    )
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text(rendered, encoding="utf-8")


def main() -> None:
    parser = argparse.ArgumentParser(description="Render quest-map.json into a standalone RPG HTML map.")
    parser.add_argument("--input", "-i", required=True, type=Path, help="Path to quest-map.json")
    parser.add_argument("--output", "-o", required=True, type=Path, help="Path to output .html file")
    parser.add_argument(
        "--theme",
        choices=["overworld", "dungeon"],
        default=None,
        help="Optional default map theme override",
    )
    args = parser.parse_args()
    render(args.input, args.output, theme=args.theme)
    print(f"Rendered RPG quest map: {args.output}")


if __name__ == "__main__":
    main()
