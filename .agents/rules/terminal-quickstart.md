---
trigger: always_on
name: terminal-quickstart
description: Quick start sequence for Strata models.
---

# Terminal Quick Start

Run `strata` (`python terminal/strata.py`). See [terminal-launch.md](terminal-launch.md), [terminal.md](terminal.md).

1. Connect: `strata status --url http://127.0.0.1:8080 --json` | `strata monitor --url http://127.0.0.1:8080`. Remote: `strata connection create work --url https://example.invalid --credential-env STRATA_TELEMETRY_KEY` -> `strata monitor --connection work`.
2. Profile & Runtime:
   - `strata profile create four-gpu --from-config /abs/model.json`
   - `strata profile set four-gpu parallel=8 batch_groups=auto max_queue=32 queue_timeout=15 batch_telemetry=true` -> `profile show four-gpu --effective`
   - `strata runtime start --profile four-gpu` (`--plan` first) -> `runtime verify` -> `restart` | `stop`
3. Calibrate & Bench:
   - `strata engine calibrate --profile four-gpu --plan|--measure --exclusive --out /abs/cal.json`
   - `--review-result /abs/cal.json` -> `--apply-result /abs/cal.json --exclusive` (`--review-rollback` -> `--rollback-result --exclusive`)
   - `strata bench run --profile four-gpu --suite serving-smoke --concurrency 4 --out /abs/bench`
