---
trigger: always_on
name: qwen4-35b
description: Qwen4-35B-A3B.
---

Main strata:.strata/GGUF(CUDA/HIP/SYCL/Metal),no strata-q4-lite. qwen4_family.Q4LITE_BACKENDS=(),package_engine.Q4LITE_PACKAGE_BACKENDS=();HIP q4_lite MIN_RUNTIME 0.1.84. Migrate strata-q4-lite:Load/strata models move-to-main/strata update/serve/qwen4_kind.move_before_start(exit fail/no strata_on_main). NV:qwen4_family.parallel_for<=8;AMD:MAIN_PARALLEL_DEFAULT_ONE(1,--batch N);STRATA_QWEN4_ON_MAIN retired(32G Arc Pro B70:Read pics off,1 req,STRATA_QWEN4_ON_MAIN=1 SYCL).
cmake -S engine -B build-q4lite -G Ninja -DCMAKE_BUILD_TYPE=Release -DSTRATA_ENABLE_CUDA=ON -DSTRATA_NATIVE_EXPERTS=ON -DSTRATA_BUILD_TESTS=OFF -DSTRATA_EXPERIMENTAL_SM60=ON -DCMAKE_CUDA_ARCHITECTURES=70 -DSTRATA_GEOMETRY=q4_lite&&cmake --build build-q4lite --target strata -j10
terminal/tools/qwen4_split_gguf.py --gguf <shard1.gguf> --out qwen4-35b-a3b-trunk40.gguf(--iq1s-as-iq1m)
terminal/tools/iq_pack.py --gguf qwen4-35b-a3b-trunk40.gguf --out pack-trunk40 --compat-bf16
tools/make_profile.py --no-base --n-layer 40 --n-expert 256
cmake -S terminal/tools/vision -B build-vision -G Ninja -DCMAKE_BUILD_TYPE=Release -DSTRATA_PORTABLE=OFF&&cmake --build build-vision --target strata-vision -j8
--native/--native-dense-gguf:trunk40;--ple-gguf:shard2(per_layer_token_embd.weight/ISTA ngram/Q8_0).Def:--kv int8 --prefill 4096;8-16:--prefill 2048 --no-prefill-borrow --vram-reserve-mib 256,STRATA_BATCH_DECODE_SHARE=2.0.STRATA_PIPED_CONCURRENT=1;--layer-split auto(8)/12,28(16x128K),--batch-mtp off(splits).NV:STRATA_EXP_MODE,STRATA_SIDE_MIXER;STRATA_SPEC_COST=1:GSQ-RCO-IQ2_S,GSQ-RCO-IQ3_S;.strata EXACT:Halo:STRATA_HALO_Q4=1,STRATA_HALO_Q4_EXACT=1;RX7900:STRATA_RDNA23=1,STRATA_RDNA23_EXACT=1(=0 off,no *_EXACT=FAST).Halo GGUF(-DSTRATA_HALO_Q4_BUILD=ON):STRATA_HALO_Q4=1,STRATA_HALO_Q4_INJECT_EXACT=1(2=halo_inject_check)."vision":{"gpu":false,"mmproj":"mmproj-BF16.gguf","model":"qwen4-35b-a3b-trunk40.gguf"}(RAM).strata launch --model-path:--family qwen4-35b-a3b --model <QUANT>(GSQ-RCO-IQ3_XXS-abliterated,AD-Uncensored-IQ3_S).
MTP:terminal/tools/qwen4_mtp_rt.py --gguf <mtp.gguf> --out mtp-rt --experts native(--experts q4_0 -402.7MB;/terminal/tools/mtp_qwen4_rt.py);terminal/data/draft_vocab.bin+rt;--mtp <dir> --spec 3 --spec-min-p 0.5(--spec 4 32G+;STRATA_MTP_STAGE0=1 GPU0);--mtp-sidecar PATH/STRATA_QWEN4_MTP_SIDECAR=PATH(--mtp off>--mtp-sidecar>env>def);/mtp:docker compose up -d;BF16 mtp.*:terminal/tools/mtp_fetch.py fetch --family qwen4-35b-a3b --out <dir>.
DFlash2(sm_75+):"drafting":"dflash2"/strata launch --drafting dflash2;tools/dflash2_pack.py(--q4_0/--q4_0-selector);--draft-tap block-input(--spec 6 --draft-conf 0.35 strata,--spec 5 --draft-conf 0.5 strata-q4-lite;no Metal).strata_control/drafting.py:"draft_model":"<path>"/"dflash2":{"pack":"<path>","family":"qwen4","tap":"block-input"}.
