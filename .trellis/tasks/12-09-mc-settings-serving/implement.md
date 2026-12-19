# Implement checklist (agent: mc-serve)

Owned files: see parent `implement.md`. Rules (no local tests/builds, commit own files, push, verify in CI): see parent `implement.md`.

1. [ ] `server/migrate-compression.sql` + append DDL to `server/database.sql` → commit `feat(db): add settings and image variant tables`.
2. [ ] `server/utils/mediaSniff.js` + `server/test/mediaSniff.test.js` → commit + push early (mc-upload depends on it).
3. [ ] `server/utils/settings.js` + `server/routes/settings.js` + mount in `server/app.js` + `server/test/settings.test.js` → commit + push early.
4. [ ] `server/routes/images.js` variant serving, list `variants`, stats `total_original_size` + `server/test/images.test.js` → commit + push.
5. [ ] Watch CI (`gh run list --branch feat/media-compression-live`), fix failures in own files.
6. [ ] Write `report.md` in this task directory.
