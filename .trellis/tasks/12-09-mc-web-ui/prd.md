# Compression UI: upload, settings, gallery

Parent: `.trellis/tasks/12-09-media-compression-live` (read its `prd.md` + `design.md` first).

## Requirements
- Upload page integrates the browser pipeline (design §8, §9).
- Admin "压缩策略" tab in settings (design §3, §9).
- Gallery thumbnails, LIVE badge + playback, size info, variant links (design §6, §9).
- `imageUrl(key, variant)` helper.

## Acceptance criteria
- [ ] Upload: HEIC accepted; per-item stage + original→output size + saving %; LIVE badge; options row obeys `allow_user_override` / `archive.mode`; response archive/live links copyable.
- [ ] Settings: tab only for admins; every policy field editable; server validation errors shown.
- [ ] Gallery: grid uses thumb URLs; LIVE rows play muted looping video on hover / long press; original vs stored size shown.
- [ ] Follows `.trellis/spec/frontend/*` (0.5rem radius, single h2, tokens); existing ids/aria-labels kept.
- [ ] GitHub Actions `web` job green.
