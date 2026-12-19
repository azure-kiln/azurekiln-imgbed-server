# Design

Authoritative contract: parent `design.md` §2, §5, §7, §10. Consumes `server/utils/settings.js` (`getCompressionPolicy`) and `server/utils/mediaSniff.js` (`sniff`) written by mc-serve — code against the contract.

Notes specific to this child:
- Make `createUploadRouter(db, CONFIG, authMiddleware, deps = {})` accept injectable `deps` (`alist`, `transcode`, `runCjxl`) so tests can mock without network or native binaries.
- multer stays disk-based (`dest: 'uploads/'`); per-field size limits enforced after multer by checking `file.size` (multer `limits.fileSize` is global → set it to 50 MB).
- `transcode.js` exports `transcodeForServer(buffer, sniffed, policy)` → `{ display: { buffer, format, mime, ext, width, height }, thumb: {buffer,width,height} | null, warnings }` and `makeArchive(buffer, sniffed, { runCjxl })` → `{ buffer, ext, mime, warnings }`. Load `sharp` lazily (`require` inside the function) so tests that do not need it still pass if it is mocked.
- Concurrency: module-level promise chain so only one sharp transcode runs at a time.
- Dockerfile runtime stage: `apt-get install -y --no-install-recommends nginx libjxl-tools` (verify package name for Debian bookworm; if unavailable, download the static libjxl release binary for linux x86_64 and put `cjxl` in `/usr/local/bin`).
- Background upload order: display first, then thumb, archive, live; then backups for all objects. Variant rows are inserted before responding (so the gallery sees them), upload failures are logged.
