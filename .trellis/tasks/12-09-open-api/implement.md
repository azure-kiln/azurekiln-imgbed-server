# Implement plan: Open API

Branch `feat/media-compression-live`. Four existing pi sessions in parallel, same working tree, strict file ownership.

| Agent | Role | Files owned |
|---|---|---|
| `mc-serve` | oa-perm | `server/routes/images.js`, `server/routes/providers.js`, `server/routes/users.js`, `server/routes/settings.js`, `server/test/images.test.js`, `server/test/settings.test.js`, `server/test/providers.test.js`, new `server/test/ownership.test.js` |
| `mc-upload` | oa-links | `server/utils/publicUrl.js`, `server/app.js`, `server/routes/upload.js`, `server/test/upload.test.js`, new `server/test/publicUrl.test.js`, `deploy/nginx.conf`, `web/nginx.conf`, `.env.example`, `docker-compose.yaml` |
| `mc-ui` | oa-token | `server/middleware/auth.js`, new `server/middleware/scope.js`, `server/routes/tokens.js`, `server/migrate-token-scopes.sql`, `server/database.sql`, `server/test/tokens.test.js`, new `server/test/scope.test.js`, `web/src/components/TokensView.vue`, `web/tests/**` (only if selectors change) |
| `mc-pipe` | oa-docs | `docs/**`, `README.md` |

Order: `mc-ui` writes and pushes `server/middleware/scope.js` FIRST (others import it); `mc-upload` pushes `server/utils/publicUrl.js` early (mc-serve imports it). Others code against design.md contracts meanwhile; do not create files owned by someone else.

Rules (same as before): no local tests/builds/dev servers/docker (only `npm install <pkg>` allowed); `git add` own files only; Conventional Commits; `git push origin feat/media-compression-live` after each commit (retry on reject, no rebase/amend/force); verify with `gh run list/watch/view --log-failed`; fix only own files, report others; write `report-<agent>.md` in this task directory; reply "DONE <name>".
