#!/usr/bin/env python3
"""Merge KEY=value pairs from updates file into target .env (replace existing keys)."""
from __future__ import annotations

import sys
from pathlib import Path


def load_updates(path: Path) -> dict[str, str]:
    out: dict[str, str] = {}
    for raw in path.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        if "=" not in line:
            continue
        k, v = line.split("=", 1)
        out[k.strip()] = v
    return out


def main() -> None:
    target = Path(sys.argv[1])
    updates_path = Path(sys.argv[2])
    updates = load_updates(updates_path)
    if not updates:
        sys.exit("no updates")

    lines = target.read_text(encoding="utf-8").splitlines()
    keys_seen: set[str] = set()
    out_lines: list[str] = []

    for line in lines:
        stripped = line.strip()
        if stripped and not stripped.startswith("#") and "=" in stripped:
            key = stripped.split("=", 1)[0].strip()
            if key in updates:
                out_lines.append(f"{key}={updates[key]}")
                keys_seen.add(key)
                continue
        out_lines.append(line)

    # Append keys that were not present
    for key, val in updates.items():
        if key not in keys_seen:
            out_lines.append(f"{key}={val}")

    target.write_text("\n".join(out_lines) + "\n", encoding="utf-8")
    print(f"merged {len(updates)} key(s) into {target}")


if __name__ == "__main__":
    main()
