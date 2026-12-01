#!/usr/bin/env python3
"""Persist manual scheme changes against the wallpaper they were made on."""
import json
import subprocess
from pathlib import Path

STATE = Path.home() / ".local/state/caelestia"
OVERRIDES = STATE / "wallpaper-scheme-overrides.json"
PREVIEW_MAP = STATE / "preview-map.json"
WALL_PATH = STATE / "wallpaper/path.txt"
SCHEME_JSON = STATE / "scheme.json"


def load_json(path: Path, default):
    try:
        return json.loads(path.read_text())
    except (OSError, ValueError):
        return default


def remember_manual() -> None:
    """Bind the just-applied manual scheme to the current wallpaper."""
    try:
        wall = WALL_PATH.read_text().strip()
        data = load_json(SCHEME_JSON, {})
        name = data.get("name", "")
        if not wall or not name:
            return

        overrides = load_json(OVERRIDES, {})
        overrides[wall] = name
        STATE.mkdir(parents=True, exist_ok=True)
        OVERRIDES.write_text(json.dumps(overrides, separators=(",", ":")))

        colours = data.get("colours")
        if colours:
            entry = {
                "name": name,
                "flavour": data.get("flavour", "default"),
                "mode": data.get("mode", "dark"),
                "variant": data.get("variant", "monochrome"),
                "colours": {k: v.lstrip("#") for k, v in colours.items()},
            }
            preview_map = load_json(PREVIEW_MAP, {})
            preview_map[wall] = entry
            PREVIEW_MAP.write_text(json.dumps(preview_map, separators=(",", ":")))

            # Push straight into the running shell so no stale preview can linger.
            subprocess.run(
                ["qs", "-c", "caelestia", "ipc", "call", "wallpaper", "schemeApplied",
                 wall, json.dumps(entry, separators=(",", ":"))],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                check=False,
            )
    except Exception:
        pass


if __name__ == "__main__":
    remember_manual()
