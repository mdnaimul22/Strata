---
trigger: always_on
name: strata-tune
description: Run single-variable tuning sweeps and automatic preset optimization with strata tune.
---

# Strata Tune

## Purpose

- Use `strata tune` to search single-variable serving and engine settings, save presets, and roll back applied changes.

## Subcommands

- `plan`: Show what a sweep will search and why items are excluded without running the engine.
- `run`: Run a bounded sweep, measure baseline and candidates, and write a report.
- `apply`: Apply a reviewed recommendation after verifying candidate runs.
- `rollback`: Restore the configuration saved before an `apply`.
- `status <job_id>`: Read a job's durable state and report (`--state-dir`, `--output {human,json}`).
- `list`: List recorded tuning jobs.
- `report`: Show the summary of the last tune.
- `auto <target>`: Measure the target configuration, test single-knob changes in interleaved rounds, keep gains above noise, and save a preset.

## Safe `strata tune auto` Rules

- Preview first with `--plan`: `strata tune auto <target> --plan`.
- Choose `--mode {quick,thorough}` (`quick`: about 20 minutes; `thorough`: up to 2 hours with 5-pair confirmation).
- Set `--goal` to `speed` (full performance), `room` (leave memory free), or `room:<MiB>` (leave specific VRAM free). Use `--leave-ram <0-50>` for system RAM reserve.
- Set `--use {chat,coding}` (`coding` includes long-prompt speed) and `--concurrency <2..8>` for multi-user workloads.
- Do not pass `--allow-small-differences` or `--allow-not-repeatable` unless non-exact output is approved.
- Pass `--no-save` to measure and report without saving a preset.
- Use `--output json` for machine-readable output.
