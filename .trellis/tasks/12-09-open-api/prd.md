# Open API for third-party web and app clients

Make the existing `/api` safe and convenient for other web sites, apps and tools (PicGo, ShareX, scripts) using API tokens. Builds on branch `feat/media-compression-live` (media compression work is already merged into that branch).

## Requirements
1. Ownership: users (and their tokens) can only list/modify/delete/back up their own images; admins via login session can manage all.
2. Token scopes: each API token has scopes `upload` / `read` / `write`; routes enforce them; token management UI can pick scopes.
3. Absolute public links: upload response and image list return absolute public URLs (display, thumb, archive, live) plus ready-made markdown/html/bbcode; stop leaking the internal AList host in upload responses.
4. Documentation: Chinese API doc, OpenAPI 3.1 spec, PicGo and ShareX configs, README link; token page shows a usage example.
5. Also fix the manual backup endpoint (`POST /api/images/:key/backup`) to back up all variants and pass `CONFIG.defaultAlist` correctly.

## Acceptance criteria
- [ ] Non-owner token/user: `DELETE /api/images/:id`, `PATCH /api/images/:key`, backup routes → 404; `GET /api/images` and `/api/stats` only show own data (admin JWT sees all).
- [ ] Token without `upload` scope → 403 on `POST /api/upload`; without `write` → 403 on delete/patch/backup; tokens can never call providers/mounts write, users, tokens, PUT settings.
- [ ] Existing tokens keep working (default scopes `upload,read,write` after migration); un-migrated DB keeps working (tokens treated as full scope).
- [ ] `POST /api/upload` response contains `links.url` etc. as absolute URLs using `PUBLIC_BASE_URL` or forwarded host; `direct_url` no longer exposes AList host; old fields still present.
- [ ] `docs/api.md`, `docs/openapi.yaml`, `docs/clients/sharex.sxcu`, `docs/clients/picgo.md` exist and match the implemented contract.
- [ ] GitHub Actions green on `feat/media-compression-live`.
