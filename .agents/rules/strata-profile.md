---
trigger: always_on
name: strata-profile
description: Manage, validate, and roll back Strata serving profiles with strata profile.
---

# Strata Profile

## Purpose

- Use `strata profile` to create, inspect, validate, update, and roll back named serving profiles.

## Read-Only Inspection

- Run `strata profile list` to view saved profiles and their revision hashes.
- Run `strata profile show <name>` to inspect a profile and its effective settings.
- Run `strata profile validate <name>` to verify the profile and its referenced run config.
- Run `strata profile history <name>` to list saved revisions.

## Safe Modification

- Preview changes with `--plan` before saving: `strata profile set <name> <key=value> --plan` (for example, `parallel=8`).
- Run `strata profile create` to save a new profile from an installed run config.
- Run `strata profile use-config` to point an existing profile to another run config file.
- Run `strata profile edit` to edit a temporary JSON copy in `VISUAL` or `EDITOR`.
- Run `strata profile rollback` to restore a previous saved revision.
- Add `--json` (`--output json`) or `--quiet` where supported.
