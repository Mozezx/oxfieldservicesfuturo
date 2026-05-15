#!/usr/bin/env python3
"""Append sslmode=require to DATABASE_URL and DIRECT_URL in a .env if missing. Idempotent."""
from __future__ import annotations

import pathlib
import sys


def main() -> int:
    path = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "/opt/ox/backend/.env")
    text = path.read_text(encoding="utf-8")
    lines = text.splitlines(True)
    out: list[str] = []
    changed = False
    keys = ("DATABASE_URL=", "DIRECT_URL=")
    for line in lines:
        if line.startswith(keys) and "sslmode=" not in line:
            nl = "\n" if line.endswith("\n") else ""
            body = line.rstrip("\n")
            prefix = (
                "DATABASE_URL="
                if body.startswith("DATABASE_URL=")
                else "DIRECT_URL="
            )
            rest = body[len(prefix) :]
            q: str | None = None
            val = rest
            if rest and rest[0] in ("'", '"'):
                q = rest[0]
                if len(rest) >= 2 and rest[-1] == q:
                    val = rest[1:-1]
            sep = "&" if "?" in val else "?"
            newval = val + sep + "sslmode=require"
            if q:
                body = prefix + q + newval + q
            else:
                body = prefix + newval
            out.append(body + nl)
            changed = True
        else:
            out.append(line)
    if changed:
        path.write_text("".join(out), encoding="utf-8")
    print("updated" if changed else "unchanged")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
