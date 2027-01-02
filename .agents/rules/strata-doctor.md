---
trigger: always_on
name: strata-doctor
description: Check environment, component inventory, profile, and live GPUs with strata doctor.
---

# Strata Doctor

## Purpose

- Use `strata doctor` to verify installed Strata components, validate a saved profile or run config, and compare selected GPUs against host hardware.

## Usage and Options

- Run `strata doctor` to check component inventory (`--components`, enabled by default).
- Pass `--profile <name|path>` to run model-specific checks against a saved profile or run config JSON file.
- Pass `--live --profile <name|path>` to query host GPUs and verify selected device indices.
  - Do not run `--live` without `--profile`. Without a profile, `--live` fails with exit code `5` (`PROFILE_NOT_SELECTED_FOR_LIVE_PROBE`).
- Use `--json` (or `--output json`) for machine-readable output (`schema_version`, `ok`, `report` with `components`, `issues`, `backend`, `devices_selected`, `live_gpu_probe`).
- Use `--quiet` to suppress human informational output.
