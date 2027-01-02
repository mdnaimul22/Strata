---
trigger: always_on
name: terminal-telemetry-fields
description: Telemetry v1.
---

GET /v1/telemetry(terminal/serve/server.py);terminal/strata_cli/client.py(bounds),monitor.py(rates),render.py(labels);opt-in:docs/TERMINAL.md.
Rules:--/null=N/A;0=real 0. Caps:<=2MiB JSON,16 devs,64 slots,50 active+50 recent reqs,32 activity(ring 128),16 stages,16 replicas;strips ctrl chars. Monitor:<=32 samples/series;inst change resets rates/sel/hist;bad sensors add gaps;Overview hides >5s(Srv/Eng keep+age).
Fallback(404 only):v1 404->/metrics+/v1/status(source=legacy-adapter);/metrics 404->/v1/status(source=status-only,quality.telemetry=unavailable). Schema/auth no fallback. Monitor key=/v1/telemetry(env);remote=HTTPS/SSH;no redirects.
sampled_at,instance.id,instance.state(ready|draining):clock,boot ID/status-only=receipt;legacy no restart ID(rate --).
model.id,loaded,vision,context:ID,bools,ctx limit/--/null(vision omitted if unreported);never infer.
work.slots_requested,slots_effective:req(N/A legacy) vs eff(status).
work.active,occupied_slots,waiting,queued:overlap(no sum)/occupied_slots -- unless unique idx+known state.
admission_*,max_queue,queue_timeouts,client_disconnect_cancels,oldest_queue_s,queue_timeout_s:caps/rejects/timeouts/cancels/wait/deadline/N/A legacy;0=real.
work.slots[],work.requests[],requests_omitted,recent[],first_engine_token_s:slot state/group,<=50 anon reqs,queue->1st-tok(not TTFT)/group!=GPU;bad slot->-- phases/group/ctx.
rates.answer_tok_s,answer_window_s,prefill_tok_s,output_tokens_server_counter:rates+counter for aggregate_output_tok_s(same inst,0<dt<=30s)/-- on 1st poll/restart/reset/bad dt.
effective_rows_window,batch_active_rows_window,batch_sample_*,stage_in_flight[],stage_sample_*:opt-in BSTAT(rows/win)&PSTAT(host %,ms+delay)/-- def;never label PSTAT GPU util.
work.slots[].replica,work.requests[].replica,topology.replica_devices[],topology.replica_stages[],work.replica_batches[],work.replica_stage_samples[]:replica ID,offset/GPU,split+vis,child BSTAT/PSTAT/no sum/avg;stage_in_flight[]&topology.stages empty in replica;quality.replica_stage_in_flight=measured_host_span(>=1 child).
topology.stages[],devices[],ram.used/total,activity.events[],totals.*,quality.*:layer ranges,NVML/AMD,RAM,redacted events,totals,quality/missing sensor=blank;unrelated GPUs in HW;check quality first.
