# Parallel agents — coordination

Source of truth for running **multiple agents in parallel**, each in its own git worktree +
branch, without colliding. Keep this file on the shared baseline (`release/mvp`) so every
worktree sees it.

## Mental model

| Layer | Who runs it | Port | Code it runs |
|-------|-------------|------|--------------|
| Postgres / Redis | Docker (main checkout) | `5433` / `6379` | shared |
| Baseline API + Front | Docker (main checkout) | `8000` / `3000` | `release/mvp` (NOT your worktree) |
| **Your dev server** | each agent, in its worktree | **own port block** | that worktree's branch |

Rule: **each worktree uses its own ports**. The DB (`5433`) is shared. Never touch the shared
Docker stack from a worktree.

## Domain lanes (one agent owns each domain, front + back)

Pick a lane; edit only its folders. Cross-lane edits must be announced.

| Lane | Owns (frontend) | Owns (backend) | Ports FE / BE |
|------|-----------------|----------------|---------------|
| **Dashboard & Analytics** | `features/dashboard/`, `routes/dashboard._index.tsx`, `routes/dashboard.analiticas.tsx` | `modules/analytics/` | `5173` / `8001` |
| **Devices** | `features/devices/`, `routes/dashboard.dispositivos.*`, `routes/activar.tsx` | `modules/devices/` | `5174` / `8002` |
| **Store** | `features/store/`, `features/admin/` (store), `routes/tienda.*`, `carrito`, `checkout.*`, `pedido.*`, `routes/admin.productos.tsx`, `routes/admin.pedidos.tsx` | `modules/store/` | `5175` / `8003` |
| **Blog** | `features/blog/`, `features/blog-admin/`, `routes/blog.*`, `routes/admin.blog.*` | `modules/blog/` | `5176` / `8004` |
| **Newsletter / Legal / SEO** | `features/newsletter/`, `features/legal/`, `features/seo/`, related routes | `modules/newsletter/` (etc.) | `5177` / `8005` |

### Shared surfaces — coordinate before editing
These are touched by many lanes; announce and rebase often:
- `frontend/app/i18n/locales/es.json` — **append keys under your own namespace**; expect merge
  conflicts, resolve additively.
- `frontend/app/root.tsx`, `frontend/app/routes.ts`, `frontend/app/config.ts`, `frontend/app/lib/`.
- `frontend/app/features/dashboard/components/` sidebar shell (nav config `lib/nav.ts`) — the
  Dashboard lane owns it; other lanes request nav entries via that lane.
- `backend/app/core/`, `backend/app/main.py`, Alembic migrations.

## How to run your worktree

**Frontend-only changes** (pega a la API baseline del Docker en `:8000`):
```bash
cd <worktree>/frontend
CI=1 pnpm install                     # first time in the worktree
CI=1 pnpm run dev -- --port <FE_PORT>  # your lane's FE port
```

**Backend changes** (baseline `:8000` runs `release/mvp`, not your code):
```bash
# terminal 1 — your worktree API (needs backend/.env → DATABASE_URL on localhost:5433)
cd <worktree>/backend
uv run uvicorn app.main:app --reload --port <BE_PORT>

# terminal 2 — your worktree front pointing at YOUR api
cd <worktree>/frontend
VITE_API_URL=http://localhost:<BE_PORT> CI=1 pnpm run dev -- --port <FE_PORT>
```

## Tests need none of this
Isolated envs, safe to run in parallel:
- Frontend: `CI=1 pnpm test` (happy-dom).
- Backend: `uv run python -m pytest` (testcontainers spins its own Postgres).

## Checklist per agent
- [ ] Own worktree + branch (`using-git-worktrees` skill).
- [ ] Claimed a lane above; editing only its folders.
- [ ] Using the lane's FE/BE ports.
- [ ] Shared files edited additively + announced.
- [ ] Did not touch the shared Docker stack.
