---
trigger: always_on
name: second-gpu
description: Experimental CUDA1-3 helper caches, --remote-expert-opt, --peer-device.
---
# CUDA1-3 Caches & Peer Tier (Experimental)
Put flags in `strata-*.json` `"args"` (not `strata launch`). Standard: [multi-gpu.md](multi-gpu.md).
- CUDA0: dense, KV, state, MTP, primary cache; CUDA1..3: extra caches (`CUDA1` before `CUDA2`).
- `--expert-cache-device1..3 N|auto`: slots/auto (>=512 MiB free/helper; explicit on Win display GPUs avoids WDDM paging).
- `--expert-cache-remote-placement stripe|layer` (`stripe` spreads ranked pairs; `layer`=`layer % num_cards`).
- WDDM pins 8 GiB host arena (`STRATA_ARENA_PIN_GIB` overrides); Linux pins all. `--resident-experts`: helpers skip RAM copy, refill from RAM.
- `--remote-expert-opt` (serve only; setup adds for 2+ GPUs w/ helpers): skip helper experts on CUDA0, swap cold helper experts w/ CPU misses, reduce partials on helpers, skip CPU act quant if no CPU experts.
- Off: `--no-remote-expert-opt`/`"remote_expert_opt":false`; no `--peer-device`; disables `--pipeline-windows`(keep 1); alters FP sum; 2-card CUDA only.
- `--peer-device N` (`N>=1`, idx in `"gpu"`): adaptive cache on CUDA `N` for decode/prompt. Needs `--expert-profile`, expert cache, visible GPU; rejects `--layer-split`, `--expert-cache-device1..3`.
- `--peer-reserve-mib M` (600), `--peer-slots N` (0=all), `--peer-adapt-swaps N` (-1=`--adapt-swaps`), `--peer-prefill-rows N` (-1=half `chunk x top-k`, 0=primary only).
- `STRATA_PEER_NO_P2P=1`: mapped host mem vs P2P; prompt uses MMQ vs fused int8.
- Experimental (off): `STRATA_PEER_DIRECT_SIGNAL=1` (mapped host flag when host idle; exact); `STRATA_PEER_AUTONOMOUS=1` (verify w/o host on `sm_120`; off if missing expert/`STRATA_ADAPT_OVERLAP=1`); `STRATA_PEER_AUTONOMOUS_LOSSY=1` (skip missing; alters output); `STRATA_PEER_AUTONOMOUS_FORCE=1` (non-`sm_120`/HIP; not over `STRATA_ADAPT_OVERLAP=1`).
- Primary: Win HIP `STRATA_PRIMARY_DEVICE=N` (no layer splits). NVIDIA: `CUDA_VISIBLE_DEVICES` + `CUDA_DEVICE_ORDER=PCI_BUS_ID`.
