---
trigger: always_on
name: exchange-rotation
description: STRATA_EXCHANGE_ROTATE=1.
---

# Exchange Rotation

- `STRATA_EXCHANGE_ROTATE=1` at start (`0`/unset = host-copy). Needs pinned, GPU-mapped resident complement & pinnable/mappable exchange buffers; else copy fallback (logs reason).
- Log: `FileExpertSource: exchange buffer rotation enabled: ...; no host commit memcpy`. Diagnostics: rotated blocks, avoided `memcpy` bytes.
- `--adapt-swaps` (max `96`) spares/layer block size (`--adapt-async 1` stages 2nd half at max size, flips ownership 1 verify window sooner). Reserve max exchange capacity at startup (no live growth). Finish compute/GPU transfers before serialized commit; `FileExpertSource::close()` frees originals.
- CPU: `g++ -std=c++20 -O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer -pthread -Iinclude engine/tests/core/exchange_storage_test.cpp -o /tmp/exchange_storage_test && /tmp/exchange_storage_test`
- CUDA: `cmake --build build --target strata exchange_storage_test file_expert_source_test && ctest --test-dir build -R '^(exchange_storage_test|file_expert_source_test)$' --output-on-failure`
- GPU: `./build/file_expert_source_test --rotation-gpu`; `compute-sanitizer --tool memcheck --error-exitcode 71 ./build/file_expert_source_test --rotation-gpu`
- Parity: `docs/bench-results/exchange-rotation-{ab,token-ids}.json`.
