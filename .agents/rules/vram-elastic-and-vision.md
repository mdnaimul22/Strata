---
trigger: always_on
name: vram-elastic-and-vision
description: Use --vram-elastic, POST /v1/vram resizing, and on-demand image encoder behavior.
---

# Elastic VRAM & Vision

## `--vram-elastic`
Enable: `"vram_elastic": true` (`--vram-elastic`), `"vram_segment_mib"` (def 512, min 64). Resizes expert cache only; dense weights, K/V, MTP head, CUDA context, prompt buffers stay in VRAM. Disables `--kv-grow`. `--layer-split`: per-GPU cache. Disabled at startup (`--vram-elastic is off: ...`) if non-`--serve`, `--peer-device`, `vram_segment_mib < 64`, HIP (NVIDIA only), or no VMM.

## `POST /v1/vram`
Headers: `Content-Type: application/json` (415), API key, trusted `Origin` (403 / `trusted_origins`).
Body: `"reserve_mib"` (>=0 int or `null` to restore `--vram-reserve-mib`; 0=none; invalid->400). Optional `"device"` (>=0 CUDA idx; `VRAM <reserve_mib> [dev]`; needs int `"reserve_mib"`, `null`->400; omit=all GPUs).
- 200: `status: "ok"` (`vram_free_mib`, `expert_cache_mib`, `expert_cache_full_mib`, `expert_slots`, `expert_slots_full`, `prompt_chunk`, `per_device`) or `"not loaded"` (stores `reserve_mib` for next load). Verify `vram_free_mib >= reserve_mib` and `expert_cache_mib` vs `expert_cache_full_mib`.
- 400 (`invalid_request_error`, engine up): see `message`. Refuses if `--vram-elastic` off, resident low-RAM, `--peer-device`, `--parallel`/`--batch` decoding, active prompt loan, or pre-resize CUDA error.
- 409: `model_busy` (300s wait). 503: `server_error` (120s timeout; unload/reload).
Shrink floor: >=128 slots + one 256-tok prompt loan; whole segments (512 MiB def), so `vram_free_mib` can trail `reserve_mib` by <1 segment. Grow/refill: maps until `reserve_mib` or full (200 smaller cache if full); restores original experts or fills adaptive-taken slots with layer's most-routed missing expert. Mid-resize fail: 400, residency unreliable -> `POST /v1/unload` + `POST /v1/load`.
Server keeps `reserve_mib` across idle unloads, `POST /v1/load`, crash restarts; forgets on server restart. Load `min_free_vram_mib` waits 15s, then 503 (`the GPU is in use by another program`). `GET /v1/status` shows `vram` (empty until first 200) and `elastic`.

## Vision (`vision.elastic`)
Default (NVIDIA 1-GPU, >=0.2.9): starts on first image, stops after `"elastic_idle_s"` (120s); room from `--vram-reserve-mib` (2048 MiB); CPU fallback if full; `"elastic": false` keeps loaded. Off by default: AMD/HIP (`"elastic": true` enables; cache won't shrink), `--layer-split`, batch slots, `--kv-grow`, `--peer-device`.
With `"vram_elastic": true`: reserves `"elastic_mib"` (2048 MiB <=1024 tok, up to 3674 MiB at 16384/0) + `reserve_mib`. Unshrinkable cache needs >=1536 MiB free or CPU reader (503 if none and start fails). Idle `elastic_idle_s` stops encoder, restores `reserve_mib` (0 if none). CPU takeover regrows cache at once. `POST /v1/vram` keeps reserve + encoder share; stop restores requested reserve. Unload stops encoder; prior images don't start it. Logs: `[strata] images:`. Tests: `terminal/serve/test_vision_elastic.py`.
