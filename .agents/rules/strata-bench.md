---
trigger: always_on
name: strata-bench
description: Run, report, and compare Strata benchmarks with strata bench.
---

# Strata Bench

## Purpose

- Use `strata bench` to run standard or serving benchmarks, summarize reports, and compare two runs.

## Running Benchmarks (`strata bench run`)

- Select one target: `--profile <name|path>` or `--url <root>` (remote `--url` requires `https://`).
- With `--profile`, pass `--no-start` to test only a running server.
- Select `--suite`:
  - `standard-v1` (default): follows `docs/BENCHMARK_PROTOCOL.md` and fixes request timeout at `1800 s`.
  - Serving suites: `serving-smoke`, `parallel-mixed-v1`, `parallel-overload-v1`, `parallel-cancel-v1`, `parallel-prefill-cancel-v1`.
- For serving suites, always pass `--out <new_directory>`.
  - Set `--concurrency` (`1`–`16`, or `1`–`64` for `parallel-overload-v1`, default `4`), `--repeat` (`1`–`5`, default `1`), `--condition <label>`, and `--request-timeout` (`1`–`600`, default `120`).
- For `standard-v1`, use `--engine {strata,other}`, `--optional-concurrency`, `--load-timeout <seconds>` (default `1800`), `--track {default,custom}`, and metadata flags (`--track-notes`, `--model-revision`, `--quantization`, `--background`).
  - Do not pass `--skip-model-hash` for official runs; it marks the run nonconforming.

## Comparing, Reporting, and Canceling

- Run `strata bench report` to summarize an existing benchmark report.
- Run `strata bench compare <baseline> <candidate>` to compare two saved runs with workload checks (`--output {human,json,markdown}`, `--out <new_file>`).
- Run `strata bench cancel` to stop an active saved-profile benchmark.
- Add `--json` (`--output json`) and `--quiet` for scripted runs.
