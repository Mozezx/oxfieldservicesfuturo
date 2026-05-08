#!/usr/bin/env python3
"""Rewrite DATABASE_URL / DIRECT_URL for Supabase pooler (IPv4) + session mode.

Use when `db.<ref>.supabase.co` resolves only to IPv6 and Docker cannot reach it.
Run on the server against ox-backend/.env (no secrets in this file).
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

REF = "pmsccdvhhhokormlvxww"
# Shared Supavisor host is region-specific; copy exact host from Dashboard → Connect if this changes.
REGION_POOLER = "aws-1-us-east-2.pooler.supabase.com"


def main() -> None:
    path = Path(sys.argv[1] if len(sys.argv) > 1 else "/opt/ox/backend/.env")
    text = path.read_text(encoding="utf-8")
    m = re.search(r"postgresql://postgres(?:\.[^:]+)?:([^@]+)@", text)
    if not m:
        sys.exit("could not parse database password from .env")
    pw = m.group(1)
    db_url = (
        f"DATABASE_URL=postgresql://postgres.{REF}:{pw}"
        f"@{REGION_POOLER}:6543/postgres?pgbouncer=true"
    )
    direct = (
        f"DIRECT_URL=postgresql://postgres.{REF}:{pw}"
        f"@{REGION_POOLER}:5432/postgres"
    )
    out_lines: list[str] = []
    for line in text.splitlines():
        if line.startswith("DATABASE_URL="):
            out_lines.append(db_url)
        elif line.startswith("DIRECT_URL="):
            out_lines.append(direct)
        else:
            out_lines.append(line)
    path.write_text("\n".join(out_lines) + "\n", encoding="utf-8")
    print("Updated DATABASE_URL and DIRECT_URL for Supabase pooler.")


if __name__ == "__main__":
    main()
