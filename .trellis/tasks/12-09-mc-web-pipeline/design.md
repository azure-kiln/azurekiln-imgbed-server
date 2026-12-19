# Design

Authoritative contract: parent `design.md` §3 (policy defaults), §5 (`meta` shape, form fields), §7, §8, §10.

Suggested module layout under `web/src/lib/media/`:
- `index.js` — public API only (re-exports + `prepareUpload`, `buildUploadForm`).
- `policy.js` — `DEFAULT_COMPRESSION_POLICY` (must equal server defaults), `resolveUploadOptions`.
- `formats.js` — `ACCEPT_ATTR`, `isAcceptedFile`, magic-byte sniff for File/Uint8Array.
- `motionPhoto.js` — pure, no DOM; same algorithm as `server/utils/motionPhoto.js`.
- `decode.js` — `createImageBitmap` path + lazy `libheif-js` (`import('libheif-js/wasm-bundle')`) for HEIC.
- `encode.worker.js` — receives `{ pixels: ImageData-like, width, height, task: 'avif'|'webp', quality, effort, maxEdge }`, uses `@jsquash/resize`, `@jsquash/avif`, `@jsquash/webp`; posts back `ArrayBuffer` (transferable).
- `workerClient.js` — promise wrapper with timeout (120 s), terminates and recreates the worker on failure.
- `__tests__/*.test.js` — `node --test` for pure modules only (`policy`, `formats`, `motionPhoto`, `buildUploadForm` with a minimal FormData polyfill if Node's global FormData is insufficient).

Check each package's README/`package.json` `exports` in `node_modules` after `npm install` to use correct import paths and init APIs (jSquash encoders are async default exports; libheif-js exposes a `HeifDecoder`). Do not guess APIs — read the installed sources.
