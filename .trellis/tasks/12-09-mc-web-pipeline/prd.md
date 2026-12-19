# Browser media pipeline

Parent: `.trellis/tasks/12-09-media-compression-live` (read its `prd.md` + `design.md` first).

## Requirements
- `web/src/lib/media/` implementing design §7 (browser motionPhoto) and §8 (public API `index.js`).
- AVIF/WebP encoding in a module Web Worker with jSquash; HEIC decode via libheif-js fallback; fallbacks and warnings per §8.
- Unit tests for pure modules wired into CI (design §10).

## Acceptance criteria
- [ ] `index.js` exports exactly the API in design §8 (names and return shape) — mc-ui depends on it.
- [ ] Motion photo detection matches server algorithm on the same vectors (modern XMP, legacy offset, Samsung SEF, non-motion, bad offset, PNG).
- [ ] `resolveUploadOptions` honours `allow_user_override`, `archive.mode` (off/optional/always), `live.mode`.
- [ ] `buildUploadForm` emits fields `image`, `thumb`, `original`, `live_video`, `meta`, `mount_key`, `is_private`.
- [ ] Vite config supports module workers and excludes WASM packages from optimizeDeps.
- [ ] `npm run test:unit` added and run in the GitHub Actions `web` job; `web` job (build + unit tests) is green.
