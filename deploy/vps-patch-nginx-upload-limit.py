#!/usr/bin/env python3
"""Usado no VPS: insere client_max_body_size 300m nos server blocks HTTPS (api/admin/portal)."""
from pathlib import Path

p = Path("/etc/nginx/sites-available/oxfieldservices.conf")
text = p.read_text()
marker = "client_max_body_size 300m"
if marker in text:
    print("nginx: já configurado")
    raise SystemExit(0)

repls = [
    (
        "server_name api.oxfieldservices.org;\n\n    location /",
        "server_name api.oxfieldservices.org;\n\n    client_max_body_size 300m;\n\n    location /",
    ),
    (
        "server_name admin.oxfieldservices.org;\n\n    location /",
        "server_name admin.oxfieldservices.org;\n\n    client_max_body_size 300m;\n\n    location /",
    ),
    (
        "server_name portal.oxfieldservices.org;\n\n    location /",
        "server_name portal.oxfieldservices.org;\n\n    client_max_body_size 300m;\n\n    location /",
    ),
]
new = text
for a, b in repls:
    if a not in new:
        print("ERRO: marcador não encontrado:", repr(a[:40]))
        raise SystemExit(1)
    new = new.replace(a, b, 1)
p.write_text(new)
print("nginx: atualizado", p)
