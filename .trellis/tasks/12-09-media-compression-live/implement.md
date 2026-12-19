# Implement plan: media compression and Live photo support

Four pi agents work in parallel in the **same working tree** on branch `feat/media-compression-live`. Conflicts are avoided by strict file ownership. Shared contract: `design.md` in this directory.

## Ownership (only edit your own files)

| Agent | Child task | Files owned |
|---|---|---|
| `mc-serve` | `.trellis/tasks/12-09-mc-settings-serving` | `server/utils/settings.js`, `server/routes/settings.js`, `server/utils/mediaSniff.js`, `server/routes/images.js`, `server/app.js`, `server/migrate-compression.sql`, `server/database.sql`, `server/test/settings.test.js`, `server/test/mediaSniff.test.js`, `server/test/images.test.js` |
| `mc-upload` | `.trellis/tasks/12-09-mc-upload-server` | `server/routes/upload.js`, `server/utils/motionPhoto.js`, `server/utils/transcode.js`, `server/utils/alist.js` (only if needed), `server/package.json`, `server/package-lock.json`, `Dockerfile`, `deploy/nginx.conf`, `web/nginx.conf`, `server/test/upload.test.js`, `server/test/motionPhoto.test.js`, `server/test/transcode.test.js` |
| `mc-pipe` | `.trellis/tasks/12-09-mc-web-pipeline` | `web/src/lib/media/**`, `web/package.json`, `web/package-lock.json`, `web/vite.config.js`, `.github/workflows/build-and-release.yml` |
| `mc-ui` | `.trellis/tasks/12-09-mc-web-ui` | `web/src/components/UploadView.vue`, `web/src/components/SettingsView.vue`, `web/src/components/GalleryView.vue`, `web/src/api.js`, `web/tests/**` (keep existing specs passing; update selectors only if you change them) |

Cross-owner imports are allowed (e.g. `mc-upload` requires `../utils/settings` and `../utils/mediaSniff`; `mc-ui` imports `../lib/media`). Code against the contract in `design.md`; if the other side is not written yet, do not create their file — wait (`git log` / `herdr agent list`) or code to the contract anyway.

## Order / dependencies

1. All four start immediately.
2. `mc-upload` depends on `settings.js` + `mediaSniff.js` exports (§3, §4) — contract is fixed, start coding now.
3. `mc-ui` depends on `web/src/lib/media/index.js` (§8) and the server responses (§3, §5, §6) — contract is fixed, start now.

## Rules

- **Never run tests, builds, dev servers or docker locally** (`npm test`, `node --test`, `vite build`, `playwright`, `docker build`). `npm install <pkg>` to update a lockfile is allowed. Static reading/grep is fine.
- Commit only your own files: `git add <your files>` (never `git add .` / `-A`), Conventional Commits, one commit per coherent chunk. If `index.lock` exists, wait a few seconds and retry. No amend, no force, no rebase, no branch switching.
- After each commit: `git push origin feat/media-compression-live`. If the push is rejected because another agent pushed, just push again (same local branch; no rebase needed).
- Verification = GitHub Actions: `gh run list --branch feat/media-compression-live --limit 5`, then `gh run watch <id> --exit-status` / `gh run view <id> --log-failed`. Fix failures in **your** files; if a failure is in another owner's file, report it to the main session instead of editing it.
- Done = your child's acceptance criteria met, latest CI run green for the jobs touching your files, final report written to your child task as `report.md` (files changed, CI run URL, open issues).

## Review gates (main session)

- After all four report: read the diff, cross-check contracts (field names, variant names, response shape), run `trellis-check` style review, update `.trellis/spec/**`, final CI green.

## Rollback

All work is on `feat/media-compression-live`; `main` is untouched. Migration is additive (new tables/columns); old code ignores them.
