# Media compression and Live photo support

## Goal

Store as many photos as possible on free-tier object storage (e.g. Cloudflare R2 10 GB) while keeping visually lossless quality. Compression runs in the browser; the server validates, stores and serves multiple variants per image. Android Live (motion) photos are detected automatically; by default only the still is kept.

## Decisions (confirmed with user 2026-12-09)

- Formats: thumbnail = WebP, display/external link = AVIF (WebP fallback), high-quality archive = JPEG XL (optional, off by default, chosen per upload).
- Compression runs in the browser. Server only validates/stores. API-token uploads (PicGo, ShareX) bypass the browser and follow an admin-configured server policy.
- Live photos: auto-detect Android motion photos (Google/Xiaomi/OPPO/vivo XMP format + Samsung SEF trailer). Global admin setting: `strip` (default, upload still only) or `keep` (store video as a separate variant, gallery plays it).
- iPhone Live Photo pairing (HEIC + MOV) is out of scope for this phase.
- Compression policy is configured globally in the admin console; uploader may choose display format and archive toggle when the admin allows it.
- No local tests/builds. All verification goes through GitHub Actions on branch `feat/media-compression-live`.

## Child tasks

| Child | Deliverable |
|---|---|
| `12-09-mc-settings-serving` | DB schema + migration, settings util/routes, media sniffing, variant serving and image list variants |
| `12-09-mc-upload-server` | Multipart variant upload, server-side motion photo handling, sharp transcode fallback, cjxl archive, per-variant backups, Docker/nginx |
| `12-09-mc-web-pipeline` | `web/src/lib/media/*` browser pipeline (`prepareUpload`), unit tests wired into CI |
| `12-09-mc-web-ui` | UploadView integration, admin "压缩策略" tab, gallery thumbnails / LIVE playback / variant links |

## Cross-child acceptance criteria

- [ ] Uploading a 10 MB Android motion photo from the web console with default policy stores one AVIF display image (+ WebP thumbnail), no video, and the result is typically < 1.5 MB in total.
- [ ] With policy `live.mode = keep`, the same upload also stores the MP4 as a `live` variant and the gallery shows a LIVE badge that plays the video on hover / long press.
- [ ] Ticking "保存 JXL 高质量存档" on a JPEG upload stores an `archive` variant produced by `cjxl` lossless JPEG transcoding (falls back to the original bytes if `cjxl` is unavailable).
- [ ] Existing `/img/<key>` links (pre-change images) keep working unchanged.
- [ ] API-token upload of a JPEG behaves per `api_upload_policy` (`keep` stores as-is; `server_transcode` stores AVIF + thumb).
- [ ] Admin can view/edit the compression policy; non-admins can read but not write it.
- [ ] GitHub Actions `test` (server `npm test`) and `web` (build + unit tests) jobs are green on the branch.

## Out of scope

iPhone Live Photo (HEIC+MOV pairing), per-user storage quotas, capacity-based mount auto-switching, re-encoding live videos, backfilling thumbnails for existing images.
