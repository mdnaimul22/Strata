---
trigger: always_on
name: strata-monitor
description: Monitor live server telemetry in TUI or one-shot mode with strata monitor.
---

# Strata Monitor

## Purpose

- Use `strata monitor` to watch live Strata server telemetry across seven views (`Overview` to `Logs`, `Connect`).
- This command is read-only. Press `q` to detach the monitor without stopping Strata.

## Non-Interactive and Agent Rules

- Pass `--once` when you run `strata monitor` in scripts or non-TTY shells.
- Do not run interactive `strata monitor` without `--once` unless a user terminal is attached. Without a TTY, it exits with code `2`.
- Use `strata monitor --once --json` (or `strata status --json`) for machine-readable output. `--json` fails with exit code `2` unless `--once` is set.

## Connection and Display Options

- Pass `--url http://127.0.0.1:<port>` when the server started outside `strata launch`. Remote `--url` targets require `https://`.
- Use `--connection <name>`, `--credential-env <var>`, and `--timeout <seconds>` (default `3`) as in `strata status`.
- Set `--interval <seconds>` (`0.5`–`30`, default `1.0`) and `--requests <count>` (`1`–`50`, default `12`). Out-of-range values exit with code `2`.
- Set `--theme {auto,dark,light,terminal}`, `--color {auto,always,never}`, `--glyphs {auto,unicode,braille,ascii}`, and `--quiet` (one-shot human mode only).
