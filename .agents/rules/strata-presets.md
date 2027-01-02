---
trigger: always_on
name: strata-presets
description: Inspect, apply, and verify saved tuning presets with strata presets.
---

# Strata Presets

## Purpose

- Use `strata presets` to manage saved tuning presets produced by `strata tune`.

## Read-Only Inspection

- Run `strata presets list` to list saved presets or filter by model and configuration.
- Run `strata presets status` to check which preset a configuration starts with and whether it is valid.
- Run `strata presets effective` to see the exact combined settings a start will run.
- Run `strata presets show` to inspect one preset in full.

## Applying, Reverting, and Checking

- Run `strata presets apply` to activate a preset (keeps the previous preset for `undo`).
- Run `strata presets undo` to restore the previous active preset or standard settings.
- Run `strata presets off` to disable saved tuning without deleting it.
- Run `strata presets recheck` to run a short check (about 2 minutes) that verifies the preset is still fast.
- Use `export`, `import`, `rename`, and `delete` to share or clean up presets.
- Run `strata presets <subcommand> --help` before running an unfamiliar subcommand.
