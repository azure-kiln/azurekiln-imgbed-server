# Implement plan: security hardening

Branch `feat/media-compression-live`, same 4 pi sessions, same working tree, strict ownership.

| Agent | Area | Files owned |
|---|---|---|
| `mc-serve` | auth / access control / serving | `server/app.js`, `server/middleware/**`, `server/routes/{auth,users,tokens,providers,settings,images}.js`, `server/utils/settings.js`, related `server/test/*` (auth, tokens, scope, providers, settings, images, ownership + new ones) |
| `mc-upload` | upload / media / storage / deploy | `server/routes/upload.js`, `server/utils/{transcode,motionPhoto,mediaSniff,alist,publicUrl}.js`, `deploy/nginx.conf`, `web/nginx.conf`, `Dockerfile`, `.dockerignore`, `docker-compose.yaml`, `.env.example`, related `server/test/*` (upload, transcode, motionPhoto, mediaSniff, publicUrl + new ones) |
| `mc-pipe` | deps / CI / supply chain / media lib | `server/package.json`, `server/package-lock.json`, `web/package.json`, `web/package-lock.json`, `.github/workflows/**`, `.github/dependabot.yml`, `web/vite.config.js`, `web/src/lib/media/**` |
| `mc-ui` | frontend / DB / docs | `web/src/**` except `web/src/lib/media/**`, `web/index.html`, `web/tests/**`, `server/database.sql`, `server/migrate-*.sql`, `docs/**`, `README.md` |

Dependency changes for server (e.g. a rate-limit package) go through mc-pipe: ask by writing the request in your findings file AND prefer dependency-free implementations to avoid blocking.

Rules: no local tests/builds/dev servers/docker (`npm install`/`npm audit` allowed); `git add` own files only; Conventional Commits, no AI/tool signature or Co-Authored-By trailers in commits; push after each commit (retry on reject; no rebase/amend/force); verify via GitHub Actions only; fix only own files; write `findings-<agent>.md` here (commit with `git add -f`); reply `DONE <name>`.
