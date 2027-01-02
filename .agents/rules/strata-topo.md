---
trigger: always_on
name: strata-topo
description: Probe GPU, PCIe, and P2P topology with strata topo.
---

# Strata Topo

## Purpose

- Use `strata topo` to measure GPU topology, PCIe link speed/width, and peer-to-peer (P2P) access before tuning `--layer-split`, `--pcie-frac`, or `--peer-device`.

## Usage and Options

- Run `strata topo` for human output, or `strata topo --json` (`--output json`) for JSON (`schema_version: 1`).
- Set `--devices 0,1` to probe only specific GPU indices.
- Set `--no-measure` to read only driver and OS properties without memory copies or kernels.
- Set `--no-p2p` (or `STRATA_PEER_NO_P2P=1`) to skip enabling peer access during measurement.
- Set `--timeout <seconds>` (default `180`) to bound probe duration.
- Set `--exe <path>` (or `$STRATA_TOPO_EXE`) to point to a specific `strata-topo` binary.

## Missing Binary Behavior

- If `strata-topo` is missing from the engine package, `$STRATA_TOPO_EXE`, and `engine/`, the command exits with code `5`.
- Build the `strata-topo` CMake target from source or update the engine package before retrying.
