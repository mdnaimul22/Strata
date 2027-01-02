---
trigger: always_on
name: strata-timeskip
description: Run bounded checkpoint, revision, verification, and apply workflows with strata timeskip.
---

# Strata Timeskip

## Purpose

- Use `strata timeskip` to checkpoint a workspace, test bounded revision attempts in an isolated candidate directory, verify checks, and apply a verified result.

## Subcommands

- `run`: Checkpoint the workspace, run bounded revision attempts, evaluate checks, and record evidence.
- `status <run_id>`: Read a run's durable state and evidence (`--state-dir`, `--output {human,json}`).
- `list`: List recorded Time-skip runs.
- `apply`: Apply the retained result to the workspace (refuses if the destination changed since checkpoint).

## `strata timeskip run` Rules

- Pass `--workspace <dir>` (the directory holding the work and optional `.strata/checks.json`) and `--prompt <text>`.
- Set `--attempts <count>` (default `2`; `0` checkpoints and checks the baseline only).
- Provide `--revise-command <cmd>` to perform one revision attempt.
  - The command runs in the candidate directory, reads `STRATA_TIMESKIP_PROMPT` and `STRATA_TIMESKIP_ATTEMPT`, and must not modify `--workspace` directly.
  - Without `--revise-command`, no revision runs and the run ends as inconclusive.
- Set `--state-dir <dir>` to override the default state directory (`$STRATA_TIMESKIP_DIR` or `$XDG_STATE_HOME/strata/time-skip`).
- Pass `--output json` for machine-readable output.
