# Compression settings API and variant serving

Parent: `.trellis/tasks/12-09-media-compression-live` (read its `prd.md` + `design.md` first).

## Requirements
- Schema + migration for `image_settings`, `image_variants`, new `image_images` columns (design §1).
- `server/utils/settings.js` + `GET/PUT /api/settings/compression` (design §3).
- `server/utils/mediaSniff.js` (design §4).
- Variant serving `?variant=` on `/api/img/:key` and `/api/direct/:key`, list/stats additions (design §6).

## Acceptance criteria
- [ ] Migration file + `database.sql` contain the DDL; code tolerates an un-migrated DB.
- [ ] GET returns defaults when table empty/missing; PUT admin-only (API token → 403, non-admin → 403), validates ranges, returns merged policy.
- [ ] `sniff()` identifies jpeg/png/gif/webp/bmp/avif/heic/jxl/svg/mp4/mov; unknown → `kind: null`.
- [ ] `/img/<key>` without variant unchanged; `?variant=thumb` falls back to display; missing archive/live → 404; bad variant → 400.
- [ ] `/api/images` rows include `variants`, `is_live`, `original_size`, `process_mode`, `width`, `height`.
- [ ] `node --test` tests for settings, mediaSniff, images routes pass in GitHub Actions.
