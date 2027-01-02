---
trigger: always_on
name: strata-status
description: Inspect Strata servers, telemetry, and hardware.
---

# Strata Status

Read-only; run `strata status` (CLI) or `strata_status` (MCP) first.

## CLI (`strata status`)

- `--url http://127.0.0.1:<port>` (e.g. `8080`) outside `strata launch`; remote `--url` requires `https://`.
- `--connection <name>` (saved), `--credential-env <var>`, `--timeout <seconds>` (default `3`), `--json` (`--output json`), `--quiet` (human only).
- **Human (`--output human`, default):** model state, in-flight/occupied slots, answer/prompt speeds, first-token latency, completed count, GPU VRAM/util/temp/power/PCIe, recent requests.
- **JSON (`--json`):** `{"schema_version": 1, "ok": true, "snapshot": ...}` (`instance`, `model`, `work`, `rates`, `topology`, `devices`, `ram`, `recent`, `totals`, `activity`, `quality`).
- **Exit:** `0` ok; `3` unreachable (`strata: cannot reach Strata server: URLError`). `--json` error: `{"schema_version": 1, "ok": false, "error": {"code": <int>, "message": "..."}}`.

## MCP (`strata_status`)

- `port` (`1024`–`65535`, default `8080`); `hardware: false` skips hardware scan (default `true`).
- `running` (`last_request`, `busy`, `activity`, `started_by`, GPU, RAM), `installed`, `hardware`, `recommendation` (paths, disk, model tier).
