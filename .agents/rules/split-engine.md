---
trigger: always_on
name: split-engine
description: All-cards strata-split on Linux.
---
# strata-split
`engine/third_party/sfnx`:splits layers across GPUs,pinned RAM sums.
- Auto(Linux,Qwen3.8-Flash-Next 48L/512E,ctx<=131072):NV 2x `sm_86`(RTX A6000)/`sm_120`(RTX PRO 6000 Blackwell) equal VRAM;AMD 4x R9700(`gfx1201`) `UD-Q4_K_XL`(`Q4_K,Q5_K,Q5_1,Q8_0`;no `IQ3_S`).Needs experts in VRAM(free-700MiB),>=~43GiB RAM,MTP(~5.2GB).
- Off:`strata launch --split-engine off`/`"split_engine":"off"`/`STRATA_SPLIT_ENGINE=0`. Force:`--split-engine on`/`"split_engine":"on"`(2-3 R9700,`IQ3_S`,`gfx1100-1103,gfx1200`,3-4 NV w/ untested notice).
- Fail->layer split(`start_engine_or_fallback,terminal/serve/server.py`);crash restarts.
- Desktop:`strata drafting plan`(no `--no-split`)->`split,mtp_needed`;Start:`strata split-engine apply`(slots def 4,lanes 1-8).`DFlash2/Off` or MTP fail->layer split(`--no-split` forces).
- Peer:NV no CUDA peer APIs(`terminal/tests/split/test_split_engine.py,tools/packaging/build_split_cuda.sh`).AMD(`gfx1201`,`tools/packaging/build_split_hip.sh,terminal/strata_control/split_engine.py`) probes kernel-store peer push;fallback host/`FNX_PEER=0`(`engine/src/split/src/hip/peer.h`).Non-`gfx1201`(`gfx1100-1103,gfx1200`):`--split-engine on`+`engine/src/split/src/hip/selftest_policy.hpp`(`FNX_SELFTEST=1` for `gfx1201`).`FNX_PF_RCCL=1`(needs peer):`librccl.so.1` dlopen(`tools/rccl_policy_test.cpp`).
- DFlash2:`strata-split-N --draft dflash2 --draft-model PACK --draft-vocab FILE`/`FNX_DRAFT=dflash2`(needs `--drafting dflash2`+`--split-engine on`,`--parallel N`);`FNX_DF2_CONF(0.35),FNX_DF2_DEFER,FNX_DF2_REFRESH,FNX_DF2_CALL_MS,FNX_DF2_TRACE,FNX_SPECULATE=0,FNX_PF_RING_SM=1`.
- Build:`-DSTRATA_BUILD_SPLIT=ON [-DSTRATA_SPLIT_CARDS="2;3"] [-DSTRATA_SPLIT_ARCH=86]` or `build_split_cuda.sh/build_split_hip.sh`.Exp 2x Arc Pro SYCL:`engine/src/split/sycl`(`strata-split-sycl-2,FNX_PF_RING_Q8,FNX_PF_RING_P3`).
