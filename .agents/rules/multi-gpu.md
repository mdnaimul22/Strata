---
trigger: always_on
name: multi-gpu
description: Layer split across GPUs.
---
# Multi-GPU Layer Split
- Cards: `strata launch --gpu 0,1`, `--gpu-roles 1=main,0=helper` (rest=`off`); source `--gpus 0,2|all`, `--layer-split auto|K[,K2..]`; Docker `GPU_ROLES`.
- JSON:`"gpu":[0,1]`,`"gpu_roles":{"1":"main","0":"helper","2":"off"}`,`"gpu_order":"as_given"`,`"layer_split":"auto"`.
- Roles:`main`(last)=head,draft,verify; first=`0..K-1`,vision; `helper`=layers,caches.
- Rules(`terminal/strata_control/gpu_roles.py`,`gpu_fit.py`): CC>=7.5(Pascal/Volta:`--gpus`+CUDA12), >=4GB VRAM(<=8GB w/ larger=`off`), same vendor, ~2GB/extra.
- `--split-skip-if-fits`(`"split_skip_if_fits":true`): card 0 if experts,KV,draft,reserve fit.
- `--trim-stage-weights`(on;`STRATA_STAGE_TRIM=0`/`--no-trim-stage-weights` off): stage weights/card.
- `--vram-reserve-later-mib N`(def:`--vram-reserve-mib`); `--prefill-pipe R`(`STRATA_PREFILL_PIPE=R`,`b/a=R`,`setup.sh --calibrate`); `--split-device D1[,D2..]`.
- `STRATA_SPLIT_OWN=1|auto`(card prompt bufs,`auto`<=12% VRAM); `STRATA_PREFILL_HELP=1`/`STRATA_PREFILL_HELP_FRAC=f`(idle card streamed experts,1-chunk MMQ<=~3.3K tok).
- `STRATA_SPLIT_MTP_BATCH=1`(batch draft KV last;`--native`+paged/ring); `STRATA_SPLIT_RING=N`(ring slots,def 96 if>=75% pairs cached).
- `STRATA_SPLIT_CHUNK16K=1`(16384 chunk AMD gfx12 vs 8192;32768 NVIDIA); `STRATA_SPLIT_LINK_MIN=r`(4)/`STRATA_SPLIT_UNIFORM=1`(slow-link scaling in `auto`).
- `STRATA_SPLIT_OVERLAP=1`/`STRATA_SPLIT_WAIT_MS`(30000,0=inf;off w/`--batch`,`--pipeline-windows`); `STRATA_ARENA_PIN_GIB=N`(0=all,WDDM 8GiB); `STRATA_SPLIT_FEWER_PCT`(20,0=off,warn `FEWER CARDS`).
- `--pipeline-windows 2`:overlap window card 0(on:AMD gfx1200/1201 `--serve`+draft 2+ stages if fits stage 0,2x Arc B `--spec 2`;off:0/`STRATA_PIPELINE_AUTO=0`,`--batch`,`--peer-device`,`--expert-cache-device1..3`;`STRATA_MTP_STAGE0=0` draft last).
- Fallback(`STRATA_SPILL_OFF=1` off,`STRATA_DEFAULTS=026` 0.2.6 reserve,`STRATA_MTP_KEEP=1` keep draft):1)trim weights 2)KV(20480->8192->4096) 3)drop draft 4)loan(128->16) 5)head->RAM 6)drop<3GiB.
- Batch:`--batch N --batch-groups G --trim-stage-weights`;`auto` searches 2-4 cards(>4 speed-scaled;cap 16);`--mmap-experts` needs `experts.bin`.
