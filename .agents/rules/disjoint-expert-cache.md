---
trigger: always_on
name: disjoint-expert-cache
description: Exclude helper-GPU experts from primary-GPU promotion candidates with STRATA_DISJOINT_ADAPT=1.
---

# Disjoint Expert Cache (`STRATA_DISJOINT_ADAPT`)

## Usage

- Set `STRATA_DISJOINT_ADAPT=1` before starting the engine (off by default).
- Apply to both server and CLI generation paths to prevent duplicate expert slots across helper and primary GPUs.
- Requires the helper-share change (`#854`) providing `RemoteExperts::holds`.

## Behavior and Constraints

- Query `RemoteExperts::holds` live for each primary promotion candidate so dynamic helper swaps stay tracked.
- Keep existing peer-tier checks and expert arithmetic unchanged.
- Treat pure-upstream GPU performance, session, vision, and cancellation regression checks as unvalidated until executed on pure upstream `main`.
