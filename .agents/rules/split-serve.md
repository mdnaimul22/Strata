---
trigger: always_on
name: split-serve
description: Prefill on one GPU, decode on another.
---
# Split Serving (`--split-serve`)
Opt-in(`off`):1 PC,2 same-vendor GPUs w/ full model;only if 1 dominates prefill,1 decode(slower than `--layer-split` on identical GPUs).
- Config:`"split_serve":{"prefill_gpu":0,"decode_gpu":1}` in `strata-<model>.json`(replaces `gpu`),or `python terminal/serve/server.py --split-serve 0,1`(prefill first,`nvidia-smi`).Rejects `replicas,--layer-split,--batch/--slots,--prompt-cache 0`.
- Keys:`prefill_gpu,decode_gpu`(req,distinct);`min_prompt_tokens`(2048,hand over if decode>=N new tok,else decode);`dir`(`/dev/shm` if fits else temp;~225MiB+14.7MiB/1000 tok `--kv int8` Qwen3.8);`shared_arena`(true,`--shared-expert-arena` Linux `/dev/shm` if fits,`false`=2 copies,or path);`prefill_args,decode_args`(none,no matching-setting changes).
- Flow:`GEN 0 prefill=1 <ids>`+`SAVE <file>` on prefill,`RESTORE <file>`+decode on decode,delete file.Fail/OOM->decode reads prompt+logs;crash restarts prefill bg.`/metrics`:`split_serve`(requests,hand-overs,fallbacks,bytes,save/restore times).
- Match:model files(size,first/last MiB),engine version,backend(`cuda/hip`,no cross-backend),`--kv,--max-context,--kv-resident,--mtp-window,STRATA_KV_ROT`,rope,control vectors,state math switches.Differ:expert cache,`--prefill`,sampling,drafting depth,expert tier.
- Limits:1 req/time(no overlap);decode holds 1 conv(hand-over replaces);images->decode GPU.
- Verify:`terminal/tools/split_serve_check.py exact`(`--adapt-swaps 0 --pcie-frac 0 STRATA_IQ_MT_MIN=1`).
