# Design

Authoritative contract: parent `design.md` §3, §5 (response), §6 (list fields), §8 (pipeline API), §9.

Notes specific to this child:
- Import only from `../lib/media` (the public `index.js`), never from internal modules.
- Process files sequentially (one encode at a time) to keep memory bounded on phones; show the stage text from `onProgress`.
- Item state shape: `{ id, file, preview, status: 'pending'|'processing'|'uploading'|'success'|'error', stage, progress, originalSize, outputSize, isLive, liveKept, warnings, error, result }`.
- Human-readable warnings map (Chinese): `avif_failed_fallback_webp` → "AVIF 编码失败，已改用 WebP", `encode_failed_passthrough` → "压缩失败，已上传原图", `kept_original_smaller` → "原图更小，保留原图", `downscaled_for_memory` → "图片过大，已缩小分辨率", `archive_stored_original` → "JXL 转换不可用，已保存原图", `archive_disabled` → "管理员已关闭存档".
- Long-press: `pointerdown` timer 350 ms → play; `pointerup`/`pointerleave` → pause + reset.
