# Audit checklist

Use it as a minimum, not a limit. Think like an attacker against a public image host with API tokens, AList-backed storage and an admin console.

## mc-serve — auth, access control, serving (server core)
- JWT: secret strength/startup check, algorithm pinning, expiry, DB status/role re-check, logout semantics.
- Login/register: rate limiting (in-memory limiter keyed by IP+username, no new heavy deps unless justified), password policy, username validation, timing-safe responses, `ALLOW_REGISTER`, bcrypt cost.
- Authorization on every route: admin checks, ownership, token scopes (§2 of open-api design), IDOR on ids/keys, mass assignment (role/status in register or user update), users route cannot demote/delete the last admin.
- `/img` + `/direct`: leads 1–2, `encodeURI`/path building, variant param validation, private images policy (document), deleted images → 404, upstream timeouts, response size limit, never follow redirects to non-http(s), SSRF via AList `raw_url` (only http/https).
- Providers/mounts: secrets never returned to non-admins (also hide `api_host`/`alist_username` from non-admins), admin-only writes, `api_host` must be http(s) URL.
- Express: `app.disable('x-powered-by')`, JSON body limit, security headers for API responses, CORS policy (env `CORS_ORIGINS`, default `*` is acceptable for bearer-only API — justify), error handler that hides stack traces, trust proxy correctness.
- SQL: every query parameterised; no string-built ORDER/LIMIT from input; `limit` clamped (e.g. ≤ 100).
- Logging: never log tokens, passwords, JWTs, AList tokens, presigned URLs.

## mc-upload — upload pipeline, media, storage, deployment
- Upload: scope + auth, per-user/IP rate limit, total size/count limits, multer temp cleanup on every path, sniff-only typing (ignore client MIME/extension), filename sanitisation for stored `original_name` (length, control chars), `meta` JSON size/shape validation, reject polyglots where possible.
- Media processing: sharp `limitInputPixels`, timeout, concurrency, decompression bombs; cjxl `execFile` args (no shell), temp dir permissions and cleanup, timeout/kill; motion photo parser bounds checks on malicious offsets/lengths (no huge allocations, no infinite loops).
- AList util: token cache scoping, no secret logging, upstream URL validation, timeouts.
- `publicUrl`: `PUBLIC_BASE_URL` validation; Host header injection when it is unset (whitelist via env or trust only forwarded host from loopback proxy); link escaping.
- nginx (both confs): `server_tokens off`, `X-Content-Type-Options nosniff`, `Referrer-Policy`, `X-Frame-Options DENY`/`frame-ancestors`, CSP for the console (must allow `wasm-unsafe-eval` and workers for the media pipeline, `blob:`/`data:` images), HSTS guidance, request timeouts, deny dotfiles (keep), body limits.
- Docker/compose: non-root runtime where feasible (or documented reason), no secrets baked into the image, `.dockerignore` excludes `.env`/`.git`/node_modules/uploads, healthcheck safe, MySQL not exposed publicly, Watchtower scope.

## mc-pipe — dependencies, CI, supply chain, browser media lib
- `npm audit` (read-only, allowed) in `server/` and `web/`; fix via minimal upgrades (`npm install pkg@version`) or overrides; justify anything left.
- GitHub Actions: least-privilege permissions per job, pin third-party actions to commit SHA (keep version comment), no script injection from `github.*` contexts, add `.github/dependabot.yml` (npm server/web + github-actions, weekly), add a CodeQL workflow for JavaScript.
- Secret scanning: search git history (`git log -p`, `git grep` across revs) for committed secrets/.env/tokens; report (do not rewrite history).
- `web/src/lib/media`: worker message validation, no `eval`/dynamic code, WASM loading from same origin only, memory/size guards.

## mc-ui — frontend, database, docs
- Frontend: no `v-html` with untrusted data; escape user content in generated markdown/html/bbcode snippets; `javascript:` URL guards on any user-controlled href; token handling (localStorage risk — keep but minimise exposure: clear on logout/401, never log); clipboard/preview safety; admin-only UI also enforced server-side (verify).
- Registration UI respects `ALLOW_REGISTER` (hide/disable when server says closed — coordinate with mc-serve on a `GET /api/auth/config` → `{ allow_register }` endpoint; mc-serve implements it).
- Database: `database.sql`/migrations have no default credentials or seeded admin with known password; add any migration needed by other agents' fixes only if they ask (otherwise none).
- Docs: `docs/security.md` (production checklist: required env vars, JWT secret generation, ALLOW_REGISTER, PUBLIC_BASE_URL, CORS, HTTPS/HSTS, Cloudflare WAF/hotlink rules, R2 spending, backups, migrations, updating); update `docs/api.md`/`docs/openapi.yaml` for new error codes/limits/endpoints after the others finish; README link.
- Final cross-review (read-only) of the whole diff for anything missed → findings.
