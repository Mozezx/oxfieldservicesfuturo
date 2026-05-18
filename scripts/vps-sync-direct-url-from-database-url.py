#!/usr/bin/env python3
"""
Rewrite DIRECT_URL to use the Supabase pooler host on port 5432 (session),
matching user/password/host from DATABASE_URL (IPv4-friendly).

The db.<ref>.supabase.co hostname often resolves only to IPv6; Docker bridge
on many VPSes cannot reach it. Pooler hostnames resolve to IPv4.
"""
from __future__ import annotations

import pathlib
import sys
from urllib.parse import quote, urlparse, urlunparse


def _parse_env_line(line: str) -> tuple[str, str] | None:
    if "=" not in line:
        return None
    k, v = line.split("=", 1)
    v = v.strip()
    if len(v) >= 2 and v[0] == v[-1] and v[0] in ("'", '"'):
        v = v[1:-1]
    return k.strip(), v


def main() -> int:
    path = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "/opt/ox/backend/.env")
    raw = path.read_text(encoding="utf-8")
    db_url: str | None = None
    lines = raw.splitlines()
    for line in lines:
        if line.startswith("DATABASE_URL="):
            p = _parse_env_line(line)
            if p:
                db_url = p[1]
            break
    if not db_url:
        print("missing DATABASE_URL")
        return 1

    u = urlparse(db_url)
    if not u.hostname or u.username is None:
        print("invalid DATABASE_URL")
        return 1

    user = quote(u.username, safe="")
    pwd = quote(u.password or "", safe="")
    netloc = f"{user}:{pwd}@{u.hostname}:5432"
    new_u = u._replace(netloc=netloc, query="sslmode=require")
    direct = urlunparse(new_u)

    out: list[str] = []
    replaced = False
    for line in lines:
        if line.startswith("DIRECT_URL="):
            out.append(f"DIRECT_URL={direct}")
            replaced = True
        else:
            out.append(line)
    if not replaced:
        out.append(f"DIRECT_URL={direct}")

    path.write_text("\n".join(out) + ("\n" if raw.endswith("\n") else ""), encoding="utf-8")
    print("direct_url_synced")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
