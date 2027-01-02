---
trigger: always_on
name: terminal
description: Strata terminal commands, runtime, ops, bundles.
---

# Strata Terminal Commands

Run `strata <cmd>` (`python terminal/strata.py`). Docs: [terminal-launch.md](terminal-launch.md), [terminal-telemetry-fields.md](terminal-telemetry-fields.md), `strata-*.md`.

- Global/Exits: `complete --shell bash|zsh|fish` (PowerShell default). `--json` (`--output json`): 1-shot (`serve --plan`, `monitor --once`, `logs`). `--output jsonl`: `serve` fg, `logs --follow`. `--quiet` hides human info. Exits: `0` ok, `5` missing/`strata code` (`--source harness`, bad `--live`), `8` drain timeout, `130` Ctrl+C (`strata code`->`5`, use `strata connect`).
- `models`: `list --installed [--install-dir ABS] [--json]` (`strata-*.json` in install/`STRATA_INSTALL_DIR`) | `inspect ID` | `list --served --connection NAME` | `import PATH --plan` (GGUF v3 `qwen4exp`/`gpt2`, bounded tensors, routed experts).
- `scan PATH --verify size|sha [--gguf-file ROLE=PATH] [--json]` (read-only; prepared->`models/qwen4-35b-a3b/prepared/<quant>` unless `--prepared-beside-files`).
- `downloads`: `add PATH | list [--json] | pause|resume|cancel ID`.
- `connection`: `create NAME --url URL [--prefix /p] [--credential-env VAR]` (var only, default `STRATA_TELEMETRY_KEY`; remote `https://`; simple prefix) | `list|show NAME [--json]` | `set NAME K=V [--plan] [--if-revision R]`.
- `config show --effective [--connection NAME] [--json]`. Order: `--url`/`--connection`>`STRATA_CONNECTION`>`STRATA_URL`>local (`--credential-env` overrides; direct URL defaults `STRATA_API_KEY`).
- Stores: `$XDG_CONFIG_HOME/strata/{connections,profiles}` (Win `%APPDATA%/Strata`) or `STRATA_{CONNECTION,PROFILE}_DIR` (abs, `0700`). Profile keys (`strata-profile.md`): `host`, `port`, `parallel`, `batch_groups`, `max_queue` (`0..4096`), `queue_timeout` (`0.1..600`s), `offline`, `batch_telemetry`. Order: CLI>profile>run config.
- `components verify [--profile NAME] [--live] [--json]` (`--live` needs `--profile`, `nvidia-smi` 5s; missing->`5`).
- `serve --profile NAME [--plan] [--output jsonl] [--ready-file ABS] [--parallel N] [--batch-groups auto|N] [--max-queue N] [--queue-timeout S] [--offline] [--batch-telemetry] [--shutdown-timeout 0..300]`: fg; non-loopback needs key; `--plan --output jsonl` invalid; `--ready-file` `0600` (`instance_id` vs `/v1/telemetry`); `--max-queue` caps `slots_effective+max_queue` (429 `admission_full`, `Retry-After: 1`); `--queue-timeout` needs `--max-queue` (429 `queue_wait_timeout`/SSE); `--offline` blocks MCP/`before_load`/remote URLs.
- `runtime`: `start [--plan] [--shutdown-timeout S] | status | verify [--load] [--wait S] | stop | cleanup --profile NAME`; `restart --profile NAME [--plan] [--startup-wait S] [--allow-source-switch] [--allow-source-migration] [--if-profile-revision R] [--if-source-sha256 S]` (state `$XDG_STATE_HOME/strata/runtime` or `STRATA_RUNTIME_DIR`, abs/`0700`; switch `--allow-source-switch`, edit `--allow-source-migration`, both need `--if-profile-revision`+`--if-source-sha256`).
- `ops`: `init|list --profile NAME` | `create RECIPE --kind runtime.restart|engine.calibrate.measure|components.verify` | `set|edit|plan|history|rollback RECIPE` | `run RECIPE [--if-revision R] [--if-profile-revision R] [--exclusive]` | `runs [--limit N]` | `result OP_ID` (500/profile; `0600`/`0700`; refuses if unfinished fills cap).
- `engine calibrate --profile NAME --plan|--measure|--review-result F|--apply-result F|--review-rollback F|--rollback-result F [--exclusive] [--out F]` (measure/apply/rollback need `--exclusive`+stopped GPUs).
- Bundle (`tools/packaging/monitor_bundle.py`): `build|verify PATH.pyz`; `install|update|rollback|commit|uninstall [BUNDLE] --target DIR [--plan] [--if-*-sha256 S]` (`<=1M` zipapp, `<=64K` manifest, `<=256K` member; `0700` parent).
- Smoke (`terminal/tools/`): `portable_monitor_smoke.py [--interactive]`, `portable_monitor_pty_smoke.py`, `minimal_cli_smoke.py`, `minimal_server_smoke.py`, `monitor_soak.py [--exercise-ui]`.
