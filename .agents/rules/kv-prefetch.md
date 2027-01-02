---
trigger: always_on
name: kv-prefetch
description: Overlap streamed KV uploads with prefill computation using STRATA_KV_PREFETCH=1.
---

# KV Prefetch Overlap (`STRATA_KV_PREFETCH`)

## Usage and Ordering

- Set `STRATA_KV_PREFETCH=1` before starting the engine (off by default).
- Start the next attention layer's streamed KV upload on a separate stream while the current layer computes.
- Reuse the existing staging pool without allocating a second KV buffer.
- Use a release event to protect the staging pool's last reader and a ready event to order the next attention consumer.
- Drain pending copies on early returns (before refilling borrowed expert slots), relayout, and destruction.

## Constraints and Validation

- Use for long-context prefill (`32K`–`64K`) when KV resides partly in RAM; provides no `8K` or decode speedup.
- Keep draft status until pure-upstream GPU speedup, bitwise parity, long-context, cancellation, image-history, and HIP/other-GPU checks pass.
