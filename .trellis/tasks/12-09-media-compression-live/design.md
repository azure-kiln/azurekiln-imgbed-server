# Design: media compression and Live photo support

This file is the shared contract for all four child tasks. Children implement against it in parallel; do not change a contract here without telling the other owners.

## 1. Data model (owner: mc-settings-serving)

New migration `server/migrate-compression.sql` (same style as other `migrate-*.sql`, `USE image_azurekiln_cn;`) and the same DDL appended to `server/database.sql`.

```sql
CREATE TABLE IF NOT EXISTS `image_settings` (
  `setting_key`   varchar(64)  NOT NULL,
  `setting_value` text         NOT NULL COMMENT 'JSON',
  `updated_by`    varchar(32)  DEFAULT NULL,
  `updated_at`    timestamp    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`setting_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='全局设置表';

CREATE TABLE IF NOT EXISTS `image_variants` (
  `id`          int(11) unsigned NOT NULL AUTO_INCREMENT,
  `image_key`   varchar(255) NOT NULL COMMENT '关联 image_images.image_key',
  `variant`     varchar(16)  NOT NULL COMMENT 'thumb|archive|live',
  `object_name` varchar(255) NOT NULL COMMENT '如 abc.thumb.webp',
  `upload_path` varchar(512) NOT NULL,
  `mime_type`   varchar(50)  DEFAULT NULL,
  `file_size`   bigint(20)   DEFAULT NULL,
  `width`       int(11) unsigned DEFAULT NULL,
  `height`      int(11) unsigned DEFAULT NULL,
  `created_at`  timestamp    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_image_variant` (`image_key`, `variant`),
  KEY `idx_image_key` (`image_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='图片衍生文件表';

ALTER TABLE image_images
  ADD COLUMN `original_size` bigint(20) DEFAULT NULL COMMENT '压缩前大小（字节）',
  ADD COLUMN `is_live` tinyint(1) NOT NULL DEFAULT '0' COMMENT '1=来源是动态照片',
  ADD COLUMN `process_mode` varchar(16) DEFAULT NULL COMMENT 'client|server|none',
  ADD COLUMN `width` int(11) unsigned DEFAULT NULL,
  ADD COLUMN `height` int(11) unsigned DEFAULT NULL;
```

`image_images` keeps exactly one row per image; its `image_key` / `upload_path` / `file_size` / `mime_type` describe the **display** object (what `/img/<key>` serves). Extra files live in `image_variants`.

Code must tolerate an un-migrated database: missing `image_settings` → defaults; missing `image_variants` or new columns → log a warning and continue (upload must still succeed with the display object only). Detect via `err.code` `ER_NO_SUCH_TABLE` / `ER_BAD_FIELD_ERROR`.

## 2. Object naming

All objects of one image live in the same directory as the display object (`${mount_path}/public/` or `${mount_path}/users/${userId}/`).

| Object | Name |
|---|---|
| display | `${hash}${ext}` where `hash = md5(display bytes)` and `ext` comes from the sniffed display format (`.avif`, `.webp`, `.jpg`, `.png`, `.gif`, `.svg`, `.bmp`, `.heic`) |
| thumb | `${hash}.thumb.webp` |
| archive | `${hash}.jxl`, or `${hash}.orig${origExt}` when the original is stored as-is |
| live | `${hash}.live.mp4` (or `.live.mov` when the container is QuickTime) |

The key is always computed by the server from received bytes (never trust a client-supplied hash).

## 3. Compression policy (owner: mc-settings-serving; consumed by all)

Stored as JSON under `image_settings.setting_key = 'compression'`. Server module `server/utils/settings.js` exports:

```js
const DEFAULT_COMPRESSION_POLICY = {
  enabled: true,                       // false → browser uploads originals untouched
  display: { format: 'avif', quality: 62, effort: 4, max_edge: 0 },   // max_edge 0 = keep resolution
  fallback_format: 'webp',             // used when AVIF encoding fails in the browser
  thumb: { format: 'webp', quality: 75, max_edge: 480 },
  archive: { mode: 'optional', default_on: false },   // 'off' | 'optional' | 'always'
  allow_user_override: true,           // uploader may pick display format (avif|webp) and archive toggle
  strip_metadata: true,
  live: { mode: 'strip' },             // 'strip' | 'keep'
  api_upload_policy: 'keep'            // 'keep' | 'server_transcode' (non-browser uploads)
};
async function getCompressionPolicy(db)           // merged with defaults, cached 30 s, defaults on missing table
function validateCompressionPolicy(input)         // → { ok: true, value } | { ok: false, error: '<中文错误>' }
async function saveCompressionPolicy(db, value, userId)   // upsert + invalidate cache, returns value
module.exports = { DEFAULT_COMPRESSION_POLICY, getCompressionPolicy, validateCompressionPolicy, saveCompressionPolicy };
```

Validation ranges: `display.format` ∈ {avif, webp}; `display.quality` 1–100; `display.effort` 0–9; `display.max_edge` 0 or 320–16384; `fallback_format` ∈ {webp}; `thumb.format` ∈ {webp}; `thumb.quality` 1–100; `thumb.max_edge` 64–1024; `archive.mode` ∈ {off, optional, always}; booleans strictly boolean; `live.mode` ∈ {strip, keep}; `api_upload_policy` ∈ {keep, server_transcode}. Unknown keys are dropped. Partial input is merged over the current/default policy before validation.

Routes (`server/routes/settings.js`, mounted under `/api` in `server/app.js`):

- `GET /api/settings/compression` — any authenticated user (JWT or API token). → `{ data: policy }`
- `PUT /api/settings/compression` — JWT + `role === 'admin'` only (API token → 403, non-admin → 403). Body = policy (partial allowed). → `{ success: true, data: policy }` or `400 { error }`.

The browser keeps an identical `DEFAULT_COMPRESSION_POLICY` constant in `web/src/lib/media/policy.js` used when the GET fails.

## 4. Media sniffing (owner: mc-settings-serving)

`server/utils/mediaSniff.js`:

```js
function sniff(buffer) // → { kind: 'image'|'video'|null, format, mime, ext }
```

Magic bytes: JPEG `FF D8 FF`; PNG `89 50 4E 47`; GIF `GIF8`; WebP `RIFF....WEBP`; BMP `BM`; ISO-BMFF `....ftyp<brand>`: brands `avif`/`avis` → avif, `heic`/`heix`/`heim`/`heis`/`mif1`/`msf1` → heic, `qt  ` → mov (video/quicktime), `isom`/`iso2`/`mp41`/`mp42`/`avc1`/`dash`/`M4V ` → mp4; JPEG XL codestream `FF 0A` or container `00 00 00 0C 4A 58 4C 20 0D 0A 87 0A` → jxl; SVG: text starts (after optional BOM/whitespace/XML prolog) with `<svg` or `<?xml` and contains `<svg`. `mif1` with an `avif` compatible brand → avif.

## 5. Upload API (owner: mc-upload-server)

`POST /api/upload` multipart (multer `.fields`). Existing fields `image`, `mount_key`, `is_private` keep their meaning, so old clients and API tokens keep working.

| Field | Required | Content | Max |
|---|---|---|---|
| `image` | yes | display file (browser: AVIF/WebP; legacy/API: any accepted original) | 50 MB |
| `thumb` | no | WebP thumbnail | 2 MB |
| `original` | no | original file for the JXL archive (only when archive is requested) | 50 MB |
| `live_video` | no | MP4/MOV extracted from a motion photo (only when policy `live.mode = keep`) | 50 MB |
| `meta` | no | JSON string (below) | — |
| `mount_key`, `is_private` | — | unchanged | — |

`meta` (sent by the browser pipeline):

```json
{
  "client_processed": true,
  "original_name": "IMG_20261209.jpg",
  "original_size": 10485760,
  "original_mime": "image/jpeg",
  "display_format": "avif",
  "width": 4032, "height": 3024,
  "is_live": true,
  "live_source": "android_xmp" | "samsung_sef" | null,
  "archive_requested": true,
  "warnings": ["avif_failed_fallback_webp"]
}
```

Server behaviour:

1. Sniff every part; reject (400, Chinese message) parts whose sniffed type is not allowed for that field: `image` → image kinds incl. avif/heic/jxl; `thumb` → webp only; `original` → any image kind; `live_video` → mp4/mov.
2. `client_processed === true` → store as received.
3. Otherwise (API token / legacy client) apply `api_upload_policy`:
   - Motion photo handling (JPEG only) always runs via `server/utils/motionPhoto.js` (§7): `live.mode = strip` → store the still only; `keep` → also store the video as `live`.
   - `keep` → display = (stripped) original. No thumb.
   - `server_transcode` → `server/utils/transcode.js` uses sharp: `.rotate()` then resize to `display.max_edge` (fit inside, no enlargement) → AVIF (`quality`, `effort`), plus WebP thumb. GIF, SVG and HEIC (sharp prebuilt cannot decode HEVC) are kept as-is. If the AVIF is not smaller than the input, keep the input. Transcodes run one at a time (simple promise queue).
4. Archive: when `original` is present (or `api_upload_policy` path and `archive.mode = always`): JPEG/PNG/GIF → `cjxl` via `child_process.execFile` (`cjxl in out.jxl` — JPEG input is lossless-transcoded by default; PNG/GIF use `-d 0`), timeout 60 s. If `cjxl` is missing/fails or the source is another format → store the original bytes as `${hash}.orig${ext}` and push warning `archive_stored_original`. If `archive.mode = off` the `original` part is ignored with warning `archive_disabled`.
5. Write `image_images` row (display) incl. `original_size`, `is_live`, `process_mode` (`client`|`server`|`none`), `width`, `height`; write one `image_variants` row per stored extra object.
6. Respond immediately as today, then upload display + variants to AList in the background, then back up **all objects** to every backup mount (one `image_backups` row per image/mount as today; status reflects all objects).

Response:

```json
{
  "success": true,
  "image_key": "<hash>.avif",
  "url": "/img/<hash>.avif",
  "direct_url": "...",
  "upload_path": "...",
  "backup_count": 1,
  "variants": { "thumb": "/img/<hash>.avif?variant=thumb", "archive": null, "live": null },
  "original_size": 10485760,
  "stored_size": 734003,
  "process_mode": "client",
  "warnings": []
}
```

`deploy/nginx.conf` and `web/nginx.conf`: raise `client_max_body_size` to `160m`.

## 6. Serving (owner: mc-settings-serving)

- `GET /api/img/:image_key?variant=thumb|archive|live` and `GET /api/direct/:image_key?variant=...`: no `variant` → unchanged behaviour. With `variant`: look up `image_variants`; serve its `upload_path` via the same AList provider of the image's mount with `Content-Type = mime_type`. Missing `thumb` → serve the display object (graceful fallback for old images). Missing `archive`/`live` → 404. Unknown variant → 400.
- `GET /api/images` rows gain: `variants` (array of present variant names, e.g. `["thumb","live"]`), `is_live`, `original_size`, `process_mode`, `width`, `height`. Use one extra query `SELECT image_key, variant FROM image_variants WHERE image_key IN (?)` for the page; tolerate missing table/columns (fallback to old SELECT).
- `GET /api/stats` gains `total_original_size` (SUM of `COALESCE(original_size, file_size)`) when the column exists.

## 7. Motion photo format (server: mc-upload-server `server/utils/motionPhoto.js` CJS; browser: mc-web-pipeline `web/src/lib/media/motionPhoto.js` ESM — same algorithm, same test vectors)

```js
detectMotionPhoto(bytes /* Buffer | Uint8Array */)
// → null | { source: 'android_xmp'|'samsung_sef', videoOffset, videoLength, stillLength, videoMime: 'video/mp4'|'video/quicktime' }
splitMotionPhoto(bytes) // → null | { still: Uint8Array, video: Uint8Array, info }
```

Algorithm (JPEG only — first bytes `FF D8 FF`, else `null`):

1. Walk JPEG markers from offset 2 until SOS (`FFDA`); for each APP1 (`FFE1`) whose payload starts with `http://ns.adobe.com/xap/1.0/\0`, decode the XMP packet as latin1 text.
2. Android XMP: motion if `GCamera:MotionPhoto="1"` or `Camera:MotionPhoto="1"` (attribute or element form) **or** `GCamera:MicroVideo="1"`.
   - Modern: parse `Container:Item` / `Container:Directory` entries in order (`Item:Semantic`, `Item:Length`, `Item:Padding`, `Item:Mime`). Secondary items are concatenated at the end of the file in directory order. Compute each secondary item's start from the end: walking items from last to first, `end = fileLen` initially; `start = end - Length`; next `end = start - Padding(of the previous item)`. The item with `Semantic="MotionPhoto"` is the video.
   - Legacy: `GCamera:MicroVideoOffset="N"` → `videoOffset = fileLen - N`.
3. Samsung SEF: file ends with ASCII `SEFT`; find the last occurrence of ASCII `MotionPhoto_Data`; video starts right after that marker; video ends at the start of the `SEFH` block if it lies after the marker, else at `fileLen - 8`.
4. Validate: bytes `[videoOffset+4, videoOffset+8)` must be `ftyp`. If not, search for `ftyp` within `[videoOffset-64KiB, videoOffset+64KiB]` and use `found-4`; if still not found → `null` (treat as a normal photo; never corrupt the file). `videoMime` = `video/quicktime` when the brand is `qt  `, else `video/mp4`.
5. `still = bytes[0, stillLength)` where `stillLength = videoOffset` (Android) or the offset of the SEF record start (Samsung: offset of `MotionPhoto_Data` minus the 8-byte record header if the bytes before it look like a header, otherwise the marker offset). Then neutralise the motion flag in place without changing lengths: replace `MotionPhoto="1"` → `MotionPhoto="0"` and `MicroVideo="1"` → `MicroVideo="0"` inside the XMP segment.

Test vectors: build synthetic buffers in tests (minimal JPEG SOI + APP1 XMP + fake SOS/EOI + `00 00 00 18 66 74 79 70 69 73 6F 6D ...` MP4 header) for: modern XMP, legacy MicroVideoOffset, Samsung SEF, non-motion JPEG, motion flag with bad offset (→ null), PNG (→ null).

## 8. Browser pipeline (owner: mc-web-pipeline) — API consumed by mc-web-ui

Location `web/src/lib/media/`. Public entry `web/src/lib/media/index.js`:

```js
export const ACCEPT_ATTR // 'image/jpeg,image/png,image/gif,image/webp,image/avif,image/heic,image/heif,image/svg+xml,image/bmp,.heic,.heif,.jxl'
export function isAcceptedFile(file)       // checks MIME or extension (HEIC often has empty file.type on Windows)
export { DEFAULT_COMPRESSION_POLICY } from './policy.js'
export function resolveUploadOptions(policy, userChoice) // → { displayFormat, archive, keepLive } honouring allow_user_override / archive.mode / live.mode
export async function prepareUpload(file, policy, options, onProgress)
// options: { displayFormat: 'avif'|'webp', archive: boolean, keepLive: boolean }
// onProgress({ stage: 'detect'|'decode'|'encode-display'|'encode-thumb'|'done', ratio: 0..1 })
// → {
//   display: Blob, displayName: string,       // e.g. 'IMG_1.avif'
//   thumb: Blob | null,
//   original: Blob | null,                    // the (live-stripped) original, only when options.archive
//   liveVideo: Blob | null,                   // only when is_live && options.keepLive
//   meta: { ...same shape as §5 meta... },
//   stats: { originalSize, outputSize }       // outputSize = display + thumb + original + liveVideo
// }
export function buildUploadForm(prepared, { mountKey, isPrivate }) // → FormData with image/thumb/original/live_video/meta/mount_key/is_private
```

Rules:
- `policy.enabled === false` → `display = file` untouched, `meta.client_processed = false` (server policy decides).
- GIF and SVG → passthrough as display (still generate a WebP thumb for GIF from the first frame; none for SVG), `client_processed = true`.
- Motion photo: `detectMotionPhoto` on JPEG bytes; strip before decoding; `liveVideo` only when `keepLive`.
- Decode: `createImageBitmap(blob)` (browsers apply EXIF orientation by default). HEIC/HEIF that the browser cannot decode → lazy-load `libheif-js` (WASM bundle) to decode to RGBA.
- Encode in a module Web Worker (`new Worker(new URL('./encode.worker.js', import.meta.url), { type: 'module' })`) using `@jsquash/avif` and `@jsquash/webp` (+ `@jsquash/resize` for `max_edge` and thumbnail). Re-encoding pixels drops EXIF/GPS (satisfies `strip_metadata`).
- AVIF failure (exception, worker OOM, > 120 s) → encode display as WebP with warning `avif_failed_fallback_webp`. WebP failure too → upload the original with `client_processed = false`, warning `encode_failed_passthrough`.
- If the encoded display is larger than the original and the original is a browser-displayable format (jpeg/png/webp/avif) → use the original as display, warning `kept_original_smaller`.
- Images with > 60 MP: downscale to `max_edge = 8192` before encoding to avoid OOM, warning `downscaled_for_memory`.
- `web/vite.config.js`: `worker: { format: 'es' }` and `optimizeDeps: { exclude: ['@jsquash/avif', '@jsquash/webp', '@jsquash/resize', 'libheif-js'] }`.

## 9. UI (owner: mc-web-ui)

- `UploadView.vue`: fetch `/settings/compression` on mount (fallback `DEFAULT_COMPRESSION_POLICY`); accept via `ACCEPT_ATTR`/`isAcceptedFile`; per item show stage (`检测`/`解码`/`压缩`/`上传`), original → output size and saving %, LIVE badge when detected (and whether video is kept). Options row (only when `allow_user_override`): display format select (AVIF/WebP), checkbox "保存 JXL 高质量存档" (shown when `archive.mode = optional`; forced on and disabled when `always`). Use `buildUploadForm`; keep XHR progress. Copy links: markdown/html/direct as today, plus archive/live links when present in the response.
- `SettingsView.vue`: new tab "压缩策略" visible only to `role === 'admin'`; form for every policy field (§3) with Chinese labels and short help text; save via `PUT /settings/compression`; show validation error from server.
- `GalleryView.vue`: grid uses `imageUrl(key, 'thumb')` (server falls back to display); LIVE badge for `is_live` rows with `live` variant; in the modal, hover (desktop) / long-press (touch) plays `imageUrl(key, 'live')` in a muted looping `<video>` overlaid on the still; show original vs stored size; links for archive/live when present.
- `web/src/api.js`: `imageUrl(key, variant)` → `${origin}/img/${encodeURIComponent(key)}${variant ? `?variant=${variant}` : ''}` (backwards compatible).
- Follow `.trellis/spec/frontend/*` (0.5rem radius, one `h2` per view, existing tokens). Keep existing ids/aria-labels.

## 10. Testing (CI only — never run tests/builds locally)

- Server: `node --test` files under `server/test/` (CI job `test`). Mock `db.query` like `server/test/tokens.test.js`. Mock AList via `require.cache` or by injecting functions; no network.
- Web: pure modules get `node --test` unit tests in `web/src/lib/media/__tests__/*.test.js`; add `"test:unit": "node --test \"src/lib/media/__tests__/*.test.js\""` to `web/package.json` and a `npm run test:unit` step to the `web` job in `.github/workflows/build-and-release.yml` (owner: mc-web-pipeline).
- Dependency changes must update the lockfile with `npm install <pkg>` (allowed; it is not a build) because CI uses `npm ci`.
