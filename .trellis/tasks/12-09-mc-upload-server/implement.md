# Implement checklist (agent: mc-upload)

Owned files: see parent `implement.md`. Rules (no local tests/builds, commit own files, push, verify in CI): see parent `implement.md`.

1. [ ] `server/utils/motionPhoto.js` + `server/test/motionPhoto.test.js` (vectors from design §7) → commit + push.
2. [ ] `npm install sharp` in `server/` (updates lockfile), `server/utils/transcode.js` + `server/test/transcode.test.js` (policy logic with mocked sharp / cjxl) → commit + push.
3. [ ] Rewrite `server/routes/upload.js` for multi-part variants, policy, archive, backups of all objects + `server/test/upload.test.js` → commit + push.
4. [ ] `Dockerfile` (cjxl), `deploy/nginx.conf` + `web/nginx.conf` (`client_max_body_size 160m`) → commit + push.
5. [ ] Watch CI, fix failures in own files.
6. [ ] Write `report.md` in this task directory.
