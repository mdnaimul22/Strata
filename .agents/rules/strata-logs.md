---
trigger: always_on
name: strata-logs
description: Inspect bounded redacted request activity with strata logs.
---

# Strata Logs

## Purpose

- Use `strata logs` to inspect bounded, redacted request lifecycle events (`queued`, `admitted`, `reading`, `first_token`, `finished`).
- This command is read-only.

## Usage and Output Modes

- Pass `--url http://127.0.0.1:<port>` when the server started outside `strata launch`. Remote `--url` targets require `https://`.
- Use `--connection <name>`, `--credential-env <var>`, and `--timeout <seconds>` (default `3`) as in `strata status`.
- Use `--source runtime` (default). `--source harness` exits with code `5` when shared local harness activity is unavailable.
- **One-shot snapshot:** Run `strata logs --json` (or `--output json`). It returns `schema_version`, `ok`, `source`, `instance_id`, `last_seq`, `retained`, and `events`.
- **Streaming follow mode:** Run `strata logs --follow` with `--output human` or `--output jsonl` until `Ctrl+C`.
  - Set `--interval <seconds>` between `0.5` and `30` (default `2`).
  - Do not combine `--json` with `--follow` or `--output jsonl` (exits with code `2`).
  - Do not use `--output jsonl` without `--follow` (exits with code `2`).
- Use `--quiet` to suppress human progress text.
