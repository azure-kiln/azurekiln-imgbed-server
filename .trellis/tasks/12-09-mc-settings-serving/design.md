# Design

Authoritative contract: parent `design.md` §1, §3, §4, §6, §10.

Notes specific to this child:
- `settings.js` cache: module-level `{ value, expiresAt }`, 30 s TTL; `saveCompressionPolicy` uses `INSERT ... ON DUPLICATE KEY UPDATE` and resets the cache.
- Admin check in `PUT`: `req.authType === 'jwt' && req.user.role === 'admin'`.
- `routes/settings.js` exports `createSettingsRouter(db, authMiddleware)`; mount in `app.js` with `app.use('/api', createSettingsRouter(db, auth))`.
- Variant serving reuses the provider/token resolution of `getDirectUrl` — refactor it to accept a `remotePath` override instead of duplicating it.
- Missing-table/column tolerance: catch `ER_NO_SUCH_TABLE` / `ER_BAD_FIELD_ERROR`, log once with `console.warn`, fall back.
