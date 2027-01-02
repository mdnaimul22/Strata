---
trigger: always_on
name: kva
description: KVA late-layer approximation (STRATA_KVA=1).
---

# KVA (`STRATA_KVA`)

- Off (`0`/unset = exact `0.2.6`); `STRATA_KVA=1` enables (defaults: split `36`, tail `2048`, min prompt `4096`).
- Scope: `Qwen3.8-Flash-Next` (`48` layers, `512` experts), CUDA/HIP only (no SYCL/Metal).
- Requires: 1 GPU, no `--batch`, `--peer-device`, or DFlash2, `pos == 0`, no images, prompt `>= STRATA_KVA_MIN_PROMPT` and `> suffix + 64`.
- Follow-ups (`pos > 0`) & checkpoints read exact; `STRATA_CKPT_REREAD` differs when active.
- Logs: `strata prefill: KVA on:` / `strata prefill: KVA configured but NOT applied: <reason>`.
- `STRATA_KVA_SPLIT=36`: 0-based 1st approx layer (`24` faster, lowers extraction/agent accuracy). `STRATA_KVA_SUFFIX=2048`, `STRATA_KVA_MIN_PROMPT=4096`.
- `STRATA_KVA_ANY_MODEL=1`: unmeasured shapes + warning (research). `STRATA_KVA_DRAFT_FLOOR=1`: draft K/V exact rows only (research; lowers acceptance).
- `STRATA_KVA_SKIP=state|moe`: `state` (default) skips attn out+MoE; `moe` runs attn half, skips MoE. `STRATA_KVA_ONLY=all|gdn|qsa`: approx `all` (default)/`gdn`/`qsa`. `STRATA_KVA_MODE=identity|oracle` (`identity` default; `linear` unimplemented).
- `STRATA_KVA_CAPTURE=<dir>` / `STRATA_KVA_CAPTURE_FP32=1`: dump `L24.bin`..`L47.bin` exact inputs (forces exact read). `STRATA_KVA_ORACLE=<dir>`: replay (needs identical prompt/chunking).
- `STRATA_KVA_GDN_NORM=1`: full GDN recurrence (A/B). `STRATA_LOGITS_DUMP=<path>`: dump verify logits (KL/top-1).
- Files: `engine/include/strata/prefill/kva.hpp`, `engine/src/prefill/{kva_test.cpp,prefill.cpp,kernels.cu}`. Call `give_back()` on skipped MoE layers to prevent issuer ring deadlock.
