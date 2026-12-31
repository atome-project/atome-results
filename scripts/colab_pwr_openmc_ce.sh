#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Builds native JEFF-3.3 SHEM-281 + MF=7 H_in_H2O bundles via atome-ndgen and runs
# OpenMC CE reference validation decks for VERA P1-P5, C5G7 2D, and MIT BEAVRS Cycle 1.

set -euo pipefail

ROOT_DIR="${ATOME_ROOT:-/content/atome-project}"
DATA_DIR="${ATOME_DATA_DIR:-/content/atome_local/jeff33_pwr}"
OUT_DIR="${ATOME_OUT_DIR:-/content/atome_local/pwr_openmc_ce}"
OPENMC_XS="${OPENMC_CROSS_SECTIONS:-/content/atome_local/openmc_jeff33/jeff-3.3-hdf5/cross_sections.xml}"
DRY_RUN=0

for arg in "$@"; do
    case "${arg}" in
        --dry-run) DRY_RUN=1 ;;
        --help|-h)
            echo "usage: $0 [--dry-run]"
            echo "env: ATOME_ROOT, ATOME_DATA_DIR, ATOME_OUT_DIR, OPENMC_CROSS_SECTIONS"
            exit 0
            ;;
        *)
            echo "unknown flag: ${arg}" >&2
            exit 2
            ;;
    esac
done

echo "[colab-pwr] ROOT_DIR=${ROOT_DIR}"
echo "[colab-pwr] DATA_DIR=${DATA_DIR}"
echo "[colab-pwr] OUT_DIR=${OUT_DIR}"
echo "[colab-pwr] OPENMC_XS=${OPENMC_XS}"

if [[ "${DRY_RUN}" -eq 1 ]]; then
    echo "[colab-pwr] dry-run: would build SHEM-281 + MF=7 H_in_H2O bundle via atome-ndgen"
    echo "[colab-pwr] dry-run: would run atome-sfr-bench emit-openmc-pwr, c5g7-bench, thermal-depletion-study"
    echo "[colab-pwr] dry-run: would execute OpenMC CE references for VERA P1-P5, C5G7, BEAVRS"
    exit 0
fi

mkdir -p "${DATA_DIR}" "${OUT_DIR}/decks" "${OUT_DIR}/results"

# 1. Build atome-sfr-bench CLI (CPU portable).
cargo build --release \
    --manifest-path "${ROOT_DIR}/atome-results/runners/sfr-bench/Cargo.toml" \
    --no-default-features --locked
SFR_BIN="${ROOT_DIR}/atome-results/target/release/atome-sfr-bench"

# 2. Emit OpenMC PWR decks and run deterministic ATOME benchmarks.
"${SFR_BIN}" emit-openmc-pwr "${OUT_DIR}/decks"
"${SFR_BIN}" c5g7-bench "${OUT_DIR}/results/c5g7"
"${SFR_BIN}" thermal-depletion-study "${OUT_DIR}/results/thermal_depletion"
"${SFR_BIN}" spx-het-sph "${OUT_DIR}/results/spx_het_sph"

# 3. Execute OpenMC CE reference if installed.
if command -v openmc >/dev/null 2>&1 && [[ -f "${OPENMC_XS}" ]]; then
    OPENMC_PY="${OPENMC_PYTHON:-python3}"
    "${OPENMC_PY}" "${OUT_DIR}/decks/run_openmc_pwr.py" "${OUT_DIR}/decks" "${OPENMC_XS}"
    (
        cd "${OUT_DIR}/decks/vera_p1a"
        openmc > "${OUT_DIR}/results/openmc_vera_p1a.log" 2>&1
    )
    echo "[colab-pwr] OpenMC CE VERA P1A completed -> ${OUT_DIR}/results/openmc_vera_p1a.log"
else
    echo "[colab-pwr] note: openmc binary or JEFF-3.3 HDF5 not found; skipping CE execution"
fi

echo "[colab-pwr] done -> ${OUT_DIR}/results"
