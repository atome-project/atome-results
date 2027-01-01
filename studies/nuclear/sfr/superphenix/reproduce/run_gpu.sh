#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# GPU reproduction runner for superphenix-multiphysics-report (ATOME-REPORT-01, v0.2.0).
set -euo pipefail

DRY_RUN=0
if [[ "${1:-}" == "--dry-run" ]]; then
  DRY_RUN=1
elif [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  echo "Usage: INPUT_DIR=./inputs OUT_DIR=./results bash run_gpu.sh [--dry-run]"
  exit 0
fi

WORK_DIR="${ATOME_WORK_DIR:-${PWD}/atome_work}"
INPUT_DIR="${INPUT_DIR:-${PWD}/inputs}"
OUT_DIR="${OUT_DIR:-${PWD}/results}"
ATOME_TAG="${ATOME_TAG:-v0.2.0}"
PTX_CACHE="${ATOME_PTX_CACHE_DIR:-${WORK_DIR}/ptx_cache}"
CLI="${WORK_DIR}/atome-nuclear/target/release/atome-cli"
BENCH="${WORK_DIR}/atome-results/target/release/atome-sfr-bench"

run() {
  if [[ "${DRY_RUN}" -eq 1 ]]; then printf '[dry-run] %s\n' "$*"; else "$@"; fi
}

run mkdir -p "${OUT_DIR}/gpu" "${PTX_CACHE}"
BUNDLE_EXTRACT="${WORK_DIR}/bundles/spx_v23_1968g_to_33g"

if [[ "${DRY_RUN}" -eq 0 && -f "${INPUT_DIR}/SHA256SUMS.txt" ]]; then
  (cd "${INPUT_DIR}" && (sha256sum -c SHA256SUMS.txt 2>/dev/null || shasum -a 256 -c SHA256SUMS.txt))
fi
if [[ -f "${INPUT_DIR}/spx_v23_1968g_to_33g.tar.gz" && ! -d "${BUNDLE_EXTRACT}" ]]; then
  run mkdir -p "${WORK_DIR}/bundles"
  run tar -xzf "${INPUT_DIR}/spx_v23_1968g_to_33g.tar.gz" -C "${WORK_DIR}/bundles"
fi

run "${CLI}" info
run "${CLI}" check-gpu
if [[ -d "${BUNDLE_EXTRACT}" || "${DRY_RUN}" -eq 1 ]]; then
  run "${CLI}" inspect-bundle "${BUNDLE_EXTRACT}"
fi

ORACLE_DIR="${WORK_DIR}/cpu_oracle"
if [[ ! -f "${ORACLE_DIR}/manifest.json" ]]; then
  run "${BENCH}" dump-oracle "${ORACLE_DIR}"
fi
run "${BENCH}" cuda-verify-oracle "${ORACLE_DIR}" --ptx-cache "${PTX_CACHE}" --out "${OUT_DIR}/gpu/oracle_parity"
if [[ -d "${BUNDLE_EXTRACT}" || "${DRY_RUN}" -eq 1 ]]; then
  run "${BENCH}" bepu-hero "${OUT_DIR}/gpu/bepu_regime_a" --regime a --precision extreme --replicas 93 --backend gpu --device 0 --ptx-cache "${PTX_CACHE}" --bundle "${BUNDLE_EXTRACT}"
  run "${BENCH}" bepu-hero "${OUT_DIR}/gpu/bepu_regime_b" --regime b --precision extreme --replicas 93 --backend gpu --device 0 --ptx-cache "${PTX_CACHE}" --bundle "${BUNDLE_EXTRACT}"
fi

if [[ "${DRY_RUN}" -eq 0 ]]; then
  {
    echo "report_id=superphenix-multiphysics-report"
    echo "mode=gpu"
    echo "software_tag=${ATOME_TAG}"
    echo "timestamp_utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "gpu=$(nvidia-smi --query-gpu=name,compute_cap,driver_version --format=csv,noheader 2>/dev/null | head -n 1 || echo unknown)"
  } > "${OUT_DIR}/gpu/PROVENANCE.txt"
  (cd "${OUT_DIR}/gpu" && find . -type f ! -name SHA256SUMS.txt | sort | xargs shasum -a 256 > SHA256SUMS.txt)
fi
echo "[run_gpu] DONE -> ${OUT_DIR}/gpu"
