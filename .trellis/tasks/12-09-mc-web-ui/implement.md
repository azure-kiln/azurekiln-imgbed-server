# Implement checklist (agent: mc-ui)

Owned files: see parent `implement.md`. Rules (no local tests/builds, commit own files, push, verify in CI): see parent `implement.md`.

1. [ ] `web/src/api.js` `imageUrl(key, variant)` → commit + push.
2. [ ] `SettingsView.vue` "压缩策略" admin tab → commit + push.
3. [ ] `UploadView.vue` pipeline integration (wait for/consume `web/src/lib/media/index.js`; if not pushed yet, code to the design §8 contract) → commit + push.
4. [ ] `GalleryView.vue` thumbs, LIVE playback, sizes, variant links → commit + push.
5. [ ] Update `web/tests/**` selectors only if changed; watch CI `web` job, fix failures in own files.
6. [ ] Write `report.md` in this task directory.
