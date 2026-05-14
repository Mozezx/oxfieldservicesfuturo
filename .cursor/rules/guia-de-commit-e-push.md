# Guia: commit, push e deploy (repos individuais + VPS)

O monorepo local (`OxFieldServices`) contém `ox-backend/` e `ox-admin/`, mas no GitHub o código público destes pacotes está em **repositórios separados** — é para lá que o VPS faz `git pull`.

## Repositórios individuais

| Pasta no monorepo | Remote Git | URL |
|-------------------|------------|-----|
| `ox-backend/` | `backend-repo` | https://github.com/Mozezx/OxFieldServices-backend.git |
| `ox-admin/` | `admin-panel` | https://github.com/Mozezx/ox-field-services-admin-panel.git |

Remotes já configurados no clone do monorepo: `git remote -v`.

## Ordem após alterar código

1. **Monorepo (histórico único)**  
   Na raiz do projeto:
   ```bash
   git add -A
   git commit -m "mensagem"
   git push origin main
   ```

2. **Espelhar para os repos individuais** (obrigatório para o VPS receber alterações em backend/admin):
   ```bash
   git subtree push --prefix=ox-backend backend-repo main
   git subtree push --prefix=ox-admin admin-panel main
   ```
   > O `git subtree push` pode demorar um pouco; só inclui o histórico da pasta indicada.

3. **VPS** (`root@187.127.230.90` — caminhos típicos em `/opt/ox/`):
   ```bash
   ssh root@187.127.230.90 "cd /opt/ox/backend && git pull --ff-only origin main"
   ssh root@187.127.230.90 "cd /opt/ox/admin && git pull --ff-only origin main"
   ```
   Depois: rebuild/restart Docker em `/opt/ox` conforme o teu `docker-compose.yml` (para aplicar código novo).

   **Só alteraste `.env` (segredos / TOConline) e não há código novo?** Não é obrigatório `git pull`. Copia o ficheiro para o servidor (ex. `scp …/ox-backend/.env root@187.127.230.90:/opt/ox/backend/.env`) e reinicia só o serviço do backend no compose. O MCP Hostinger **não substitui** SCP para `.env` neste VPS (Docker Manager pode não estar disponível na API).

## Nota

Alterações só no monorepo (`git push origin`) **não** atualizam automaticamente `OxFieldServices-backend` nem `ox-field-services-admin-panel`; sem o passo **subtree push**, o `git pull` no VPS continua “Already up to date” em relação ao que alteraste no monorepo.
