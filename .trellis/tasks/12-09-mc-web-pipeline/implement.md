# Implement checklist (agent: mc-pipe)

Owned files: see parent `implement.md`. Rules (no local tests/builds, commit own files, push, verify in CI): see parent `implement.md`.

1. [ ] `policy.js`, `formats.js`, `motionPhoto.js` + unit tests; `web/package.json` script `test:unit`; CI step in `.github/workflows/build-and-release.yml` (web job, after build) → commit + push early.
2. [ ] Create `index.js` with the full public API early (even if `prepareUpload` is initially a passthrough) so mc-ui can import it → commit + push.
3. [ ] `npm install @jsquash/avif @jsquash/webp @jsquash/resize libheif-js` in `web/`; `vite.config.js` worker/optimizeDeps → commit + push.
4. [ ] `decode.js`, `encode.worker.js`, `workerClient.js`, full `prepareUpload` with fallbacks/warnings → commit + push.
5. [ ] Watch CI (web job build + unit tests), fix failures in own files.
6. [ ] Write `report.md` in this task directory.
