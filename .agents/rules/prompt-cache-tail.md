---
trigger: always_on
name: prompt-cache-tail
description: Save one extra checkpoint near the prompt end with --prompt-cache-tail.
---

# Prompt Cache Tail (`--prompt-cache-tail`)

## Usage and Constraints

- Pass `--prompt-cache-tail` (off by default) to save at most one extra mid-prompt checkpoint near the prompt end.
- Applies only to single-GPU `--serve` with positive `--prompt-cache` and `--prompt-cache-every` (`> 0`).
- Selects the first completed batched-prefill chunk boundary within one actual chunk (`--prefill auto` or `--prefill N`) of the prompt end, excluding the `--short-read` suffix.
- Does not split prefill chunks or alter the periodic checkpoint schedule; skips duplicate save if a periodic checkpoint matches.
- Evicts the tail checkpoint first (only one stays alive; root is never dropped) so periodic checkpoints are never evicted.

## Checkpoint Cadence vs. Read Cuts

- `--prompt-cache-every` saves at batched-prefill chunk boundaries without splitting reads (`0` disables both periodic and tail checkpoints).
- Reads split only at re-reads (`STRATA_CKPT_REREAD`), system-prompt root (`--prompt-cache-root`), message boundaries (`STRATA_CACHE_MESSAGE_BOUNDARY`), and the last-turn start.
