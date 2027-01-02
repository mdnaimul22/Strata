---
trigger: always_on
name: terminal-launch
description: strata launch.
---

docs/terminal-previews/launch-*.txt.
curl -fsSL --connect-timeout 15 --max-time 120 https://github.com/Niko1221/Strata/releases/latest/download/install.sh -o install.sh && sh install.sh;irm -TimeoutSec 120 https://github.com/Niko1221/Strata/releases/latest/download/install.ps1 | iex.
strata launch(TUI:arrows,Enter,Esc,?,q,o:local,t:key),--plan,--yes --no-tui,--status,--stop,--show-key,--list-presets,--delete-preset NAME,--restart,--open,--output human|json.
--preset/--save-preset NAME(launch-presets/,launch-<name>);--family,--model,--model-path PATH,--custom-label NAME(local/catalog;strata models remove ID);--data-dir DIR,--move-data;--context SIZE(32k-512k/tok),--kv FORMAT(int8,q4_0,k8v4,fp16,fp8,fp32);--vision off|on|gpu|cpu(terminal/strata_control/vision_reader.py;<24GB CPU,>=24GB GPU),--parallel N(1-64,DFlash2=1);--mtp on|off,--drafting auto|mtp|dflash2|off(dflash2:Qwen3.8-Flash-Next->MTP);--gpu LIST,--gpu-roles LIST(1=main,0=helper;[multi-gpu.md](multi-gpu.md));--tune quick|thorough|skip,--tune-allow-small,--retune(needs --tune);--set KEY=VALUE(off=del),--vram-reserve-mib N,--pool-cores LIST(2-14:2);--access local|lan|cloudflare|tailscale,--port N(cloudflared/Tailscale);--api-key KEY,--api-key-env NAME,--new-key,--no-api-key(auto);--feed URL|DIR(STRATA_UPDATE_FEED).
Prio(launch/<name>.json):1)CLI->2)user_args/args->3)Calibrated(strata engine calibrate --apply-result;clr:model/ctx)->4)Auto.--set draft-conf=off keeps DFlash2(--drafting off|mtp).Conflict:match->URL(exit 6 loading);mismatch->TUI/--no-tui err(unless --restart/--port).
run-defaults.json:~/.config/strata/run-defaults.json(Unix),%APPDATA%\Strata\run-defaults.json(Win);server-only(sampling,reasoning_budget_tokens,fit_max_tokens,anthropic_thinking,effort_position,aliases,idle_unload_s,lazy_load,engine_silence_s,api_monitor,undeclared_tool_calls);no desktop.
Monitor(1-7):1:/metrics,2-6:Srv/Req/Eng/HW/Log,7:Connect(c/w/h/k),q:quit;STRATA_GLYPHS=unicode|ascii|solid.
strata connect <app>:opencode,codex,claude,omp,pi,hermes,openclaw(--write,--check,--output json,--url,--key,--key-env,--model,--context,--preset,--yes,--show-key);CLAUDE_CODE_MAX_CONTEXT_TOKENS,OpenCode limit.input,Hermes>=64K,OpenClaw Node>=24.16.
(terminal/strata_control/discovery.py):strata models list(--install-dir/STRATA_INSTALL_DIR,Terminal dir,settings.json,%LOCALAPPDATA%\Strata\install,$XDG_DATA_HOME/strata/install);strata models import PATH --plan,explain NAME [--data-dir FOLDER] [--output json].
no engine:dl,exit 0;Arc:strata update SYCL([INTEL_ARC.md](INTEL_ARC.md)),no container/mixed GPUs.
