# Design: Open API

Shared contract for the four parallel agents. Do not change it without telling the other owners.

## 1. Token scopes (owner: oa-token / agent mc-ui)

- Migration `server/migrate-token-scopes.sql` (+ same DDL in `server/database.sql`):
  `ALTER TABLE user_api_tokens ADD COLUMN scopes varchar(64) NOT NULL DEFAULT 'upload,read,write' COMMENT '逗号分隔: upload,read,write';`
- Valid scopes: `upload`, `read`, `write`. Stored as sorted, comma-joined string.
- `server/middleware/auth.js`: JWT → `req.scopes = new Set(['upload','read','write'])`; token → parse `t.scopes`. If the query fails with `ER_BAD_FIELD_ERROR` (un-migrated), retry the old query and grant all three scopes.
- New `server/middleware/scope.js`:
  ```js
  function requireScope(...anyOf)   // express middleware; JWT always passes; token needs at least one of anyOf → else 403 { error: '令牌缺少 <scope> 权限', code: 'insufficient_scope' }
  function denyToken(req, res, next) // 403 { error: '该接口仅限登录会话调用', code: 'token_not_allowed' } when req.authType === 'token'
  function isAdminSession(req)       // req.authType === 'jwt' && req.user?.role === 'admin'
  module.exports = { requireScope, denyToken, isAdminSession };
  ```
- `server/routes/tokens.js`: `POST /api/tokens { name, scopes? }` (default `['upload']`, validate subset, at least one); `PUT /api/tokens/:id { status?, scopes? }`; `GET` rows include `scopes` array.
- `web/src/components/TokensView.vue`: scope checkboxes on create (default upload only) and per-token edit; scope badges in the list; collapsible "调用示例" card with curl upload example using `window.location.origin`, the PicGo/ShareX field names (`image`, JSON path `links.url`), and a note that full docs are in the repo `docs/api.md`.

## 2. Route scope map (owners: oa-perm for images/providers/users/settings, oa-links for upload)

| Route | Requirement |
|---|---|
| `POST /api/upload` | `requireScope('upload')` |
| `GET /api/settings/compression`, `GET /api/mounts` | `requireScope('upload','read')` |
| `GET /api/images`, `GET /api/stats`, `GET /api/images/:key/backups` | `requireScope('read')` |
| `DELETE /api/images/:id`, `PATCH /api/images/:key`, `POST /api/images/:key/backup` | `requireScope('write')` |
| providers CRUD, `POST/PUT/DELETE /api/mounts`, `/api/users*`, `PUT /api/settings/compression` | `denyToken` (JWT only, existing admin checks stay) |
| `/api/tokens*` | unchanged (`jwtOnly`) |
| `GET /api/img/:key`, `GET /api/direct/:key` | public, unchanged |

## 3. Ownership (owner: oa-perm / agent mc-serve)

- `isAdminSession(req)` → may see/modify all images. Everyone else (non-admin JWT, any token incl. an admin's token) → only rows with `uploader_id = req.user.id`.
- `GET /api/images`: add `AND i.uploader_id = ?` for non-admin-session; optional `?mine=1` for admins.
- `DELETE /api/images/:id`, `PATCH /api/images/:key`, `GET/POST /api/images/:key/backup(s)`: non-owner → `404 { error: '图片不存在' }`.
- `GET /api/stats`: non-admin-session → image counts/sizes only for own images; provider/mount/user counts only for admin session (else omit or 0).
- Image list rows gain `links` (see §4) built with `buildImageLinks`.
- Manual backup (`POST /api/images/:key/backup`): back up the display object **and all `image_variants` objects** (download each via the main provider, upload to the same relative name on the backup mount), and pass `CONFIG.defaultAlist` (not `CONFIG`) to `alist.uploadToBackup` — match how `server/routes/upload.js` does background backups.

## 4. Public links (owner: oa-links / agent mc-upload)

- `server/app.js`: `CONFIG.publicBaseUrl = (process.env.PUBLIC_BASE_URL || '').replace(/\/+$/, '')`; `app.set('trust proxy', 'loopback')`.
- New `server/utils/publicUrl.js`:
  ```js
  function resolveBaseUrl(req, CONFIG)  // CONFIG.publicBaseUrl || `${req.protocol}://${req.get('host')}` (honours X-Forwarded-Proto/Host via trust proxy)
  function buildImageLinks(baseUrl, imageKey, variantNames = [], name = imageKey)
  // → { url, thumb, archive, live, markdown, html, bbcode }
  //   url = `${baseUrl}/img/${encodeURIComponent(imageKey)}`; thumb/archive/live = `${url}?variant=<v>` when present (thumb always present — server falls back), else null
  //   markdown = `![${name}](${url})`, html = `<img src="${url}" alt="${name}">`, bbcode = `[img]${url}[/img]` (escape `]`/`"`/`<` in name)
  module.exports = { resolveBaseUrl, buildImageLinks };
  ```
- `POST /api/upload` response: keep all existing fields (`url` stays relative `/img/<key>`, `variants` stays relative) and add `links` (absolute); set `direct_url = links.url` (no AList host).
- `deploy/nginx.conf` + `web/nginx.conf`: add `proxy_set_header X-Forwarded-Proto $scheme;` and `X-Forwarded-Host $host;` to `/api/` and `/img/` locations.
- `.env.example` + `docker-compose.yaml`: document `PUBLIC_BASE_URL` (e.g. `https://img.example.com`, optional).

## 5. Docs (owner: oa-docs / agent mc-pipe)

- `docs/api.md` (Chinese): overview, base URL, auth (`Authorization: Bearer <token>`, scopes table, how to create tokens), errors (`{ error, code? }`, 400/401/403/404/413/500), every token-callable endpoint with request/response examples (from §2), upload multipart fields incl. optional client-side compression fields (`thumb`, `original`, `live_video`, `meta`) and how `api_upload_policy` applies when `meta.client_processed` is absent, Live photo handling, variants and `?variant=`, rate/size limits (50 MB per file, 160 MB request), curl / JavaScript `fetch` / Python `requests` examples.
- `docs/openapi.yaml`: OpenAPI 3.1, bearerAuth, schemas for UploadResponse, ImageRow, Links, CompressionPolicy, Error.
- `docs/clients/sharex.sxcu`: ShareX custom uploader (`RequestMethod POST`, `RequestURL https://your-domain/api/upload`, `Headers.Authorization`, `Body MultipartFormData`, `FileFormName image`, `URL {json:links.url}`, `ThumbnailURL {json:links.thumb}`, `ErrorMessage {json:error}`).
- `docs/clients/picgo.md`: PicGo with `picgo-plugin-web-uploader` (url, paramName `image`, jsonPath `links.url`, customHeader `{"Authorization":"Bearer <token>"}`), plus uPic/Flameshot notes if trivial.
- `README.md`: short "API" section linking to the docs.
- Docs must match the code: read the final implementations by the other agents (`git log`, the files) before finishing.

## 6. Testing

CI only (never run tests/builds locally). Server tests under `server/test/` with mocked `db.query` (see existing tests). Each owner adds/updates tests for their routes; update existing tests that break due to the new scope/ownership rules (owner of the route fixes them).
