---
trigger: always_on
name: prefill-head-alias
description: Share output head VRAM with prompt buffers (--prefill-head-alias).
---

# Lend Output Head VRAM (`--prefill-head-alias`)

- Off by default; use only on small GPUs (e.g., 8 GB) to share native output head VRAM with prompt buffers without lowering `--vram-reserve-mib`, enabling `2,048`-token chunks vs `512`–`768`.
- **Startup:** after MTP copies draft-head rows, unload head; size `--expert-cache auto` with head VRAM counted free. Prompt path borrows slots `1..N` (keeps `0`) and picks largest chunk in `2048`, `1536`, `1024`, `512` with `512 MiB` spare.
- **Per-request:** unload head if loaded, rebuild layout, read prompt, refill lent slots, free prompt buffers, reload head before decode. CUDA graphs store head address; if reload moves it, engine errors and server restarts it.
- **Rejects if:** no `--serve`, `--batch`, `--pipeline-windows`, >1 GPU, `--layer-split`, `--short-read > 0`, fixed `--expert-cache > 1`, no `--mtp`, or no native output head.
- **Costs/Limits:** adds ~`275 ms`/req (`255 ms` reload + `20 ms` layout), refills nearly all slots; `<= 512` fresh tokens slower, > `512`–`2048` faster. Verify captures down to `0 MiB` free (paging risk). Tested only on CUDA (`sm_120`, Windows) with Qwen3.8-Flash-Next `IQ3_XXS`; untested on Linux, HIP, SYCL (`Prefill::init` refuses hybrid layout on SYCL).
