# Production security hardening

The system goes to production. Audit every layer and close every security hole found, without breaking existing features or the contracts in `12-09-media-compression-live/design.md` and `12-09-open-api/design.md`.

## Requirements
- Each agent audits its area (see `implement.md`) line by line, fixes every confirmed issue in its own files, adds regression tests (CI only), and records findings.
- Issues found in another agent's files go into your findings file under "Cross-owner" with file:line, impact and suggested fix — the main session forwards them.
- Behaviour changes visible to users/operators (new env vars, new error codes, closed registration, etc.) must be documented (mc-ui owns docs).

## Known confirmed leads (must be fixed)
1. `/api/img/:key` and `/api/direct/:key` fall back to `${ALIST_MOUNT_PATH}/${key}` for unknown or deleted keys → arbitrary/private/deleted file read on the default mount, `%2F`/`..` path traversal. Must return 404 unless an active DB row exists; never build paths from the raw param. (mc-serve)
2. `/img` sets `Content-Type` from the upstream response and serves SVG inline on the console origin → stored XSS → token theft from localStorage. Force type from DB/whitelist, `X-Content-Type-Options: nosniff`, SVG with `Content-Security-Policy: default-src 'none'; style-src 'unsafe-inline'; sandbox` (+ consider `Content-Disposition`), never serve text/html. (mc-serve)
3. `JWT_SECRET` defaults to `change_this_secret` → token forgery. Refuse to start when missing/weak in production; pin `algorithms: ['HS256']`. (mc-serve)
4. JWT sessions ignore later user bans/role changes → check `users.status`/`role` from DB on every JWT request (cheap query or short cache). (mc-serve)
5. 500 responses leak `detail: err.message`. Remove details from responses, keep them in logs. (owner of each file)
6. No brute-force protection on login/register and no upload rate limit. (mc-serve: auth; mc-upload: upload)
7. Public self-registration lets anyone consume free storage. Add `ALLOW_REGISTER` env (default `false`) and/or admin toggle; first-user bootstrap must still be possible. (mc-serve + mc-ui UI/docs)
8. `npm install` reported server 10 / web 3 vulnerabilities. (mc-pipe)

## Acceptance criteria
- [ ] All 8 leads fixed with tests; every additional finding either fixed or documented with justification.
- [ ] `findings-<agent>.md` written by each agent (severity, file:line, fix commit).
- [ ] `docs/security.md` deployment hardening guide; API docs updated for changed behaviour.
- [ ] GitHub Actions green on `feat/media-compression-live`.
