# Server upload pipeline for variants and Live photos

Parent: `.trellis/tasks/12-09-media-compression-live` (read its `prd.md` + `design.md` first).

## Requirements
- Multipart `POST /api/upload` with `image`, `thumb`, `original`, `live_video`, `meta` (design §5); old single-`image` clients keep working.
- Server-side motion photo detection/strip/keep for non-browser uploads (`server/utils/motionPhoto.js`, design §7).
- `api_upload_policy` handling incl. sharp transcode (`server/utils/transcode.js`) and cjxl archive (design §5 steps 3–4).
- Store variants in AList + `image_variants`, back up all objects to backup mounts.
- Docker image ships `cjxl`; sharp works in `node:22-bookworm-slim`; nginx body limit 160m.

## Acceptance criteria
- [ ] Browser-style request (client_processed) stores display + thumb (+ original→archive, + live) with correct names (design §2) and response shape (design §5).
- [ ] Legacy request with only `image` still works; motion photo JPEG gets stripped when `live.mode=strip`.
- [ ] `server_transcode` produces AVIF + WebP thumb; GIF/SVG/HEIC passthrough; never larger than input.
- [ ] Archive: JPEG → `.jxl` via cjxl; cjxl missing → `.orig.<ext>` + warning.
- [ ] Wrong part types → 400 with Chinese error; temp files always cleaned up.
- [ ] `node --test` tests (upload with mocked db/alist/transcode, motionPhoto vectors, transcode policy logic) pass in GitHub Actions.
