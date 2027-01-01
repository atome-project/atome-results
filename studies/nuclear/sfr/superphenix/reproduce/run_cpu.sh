#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# CPU reproduction runner for superphenix-multiphysics-report (ATOME-REPORT-01, v0.2.0).
set -euo pipefail

DRY_RUN=0
if [[ "${1:-}" == "--dry-run" ]]; then
  DRY_RUN=1
elif [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  echo "Usage: INPUT_DIR=./inputs OUT_DIR=./results bash run_cpu.sh [--dry-run]"
  exit 0
fi

WORK_DIR="${ATOME_WORK_DIR:-${PWD}/atome_work}"
INPUT_DIR="${INPUT_DIR:-${PWD}/inputs}"
OUT_DIR="${OUT_DIR:-${PWD}/results}"
ATOME_TAG="${ATOME_TAG:-v0.2.0}"
CLI="${WORK_DIR}/atome-nuclear/target/release/atome-cli"
BENCH="${WORK_DIR}/atome-results/target/release/atome-sfr-bench"

run() {
  if [[ "${DRY_RUN}" -eq 1 ]]; then printf '[dry-run] %s\n' "$*"; else "$@"; fi
}

run mkdir -p "${OUT_DIR}/cpu"
BUNDLE_EXTRACT="${WORK_DIR}/bundles/spx_v23_1968g_to_33g"

if [[ "${DRY_RUN}" -eq 0 && -f "${INPUT_DIR}/SHA256SUMS.txt" ]]; then
  (cd "${INPUT_DIR}" && (sha256sum -c SHA256SUMS.txt 2>/dev/null || shasum -a 256 -c SHA256SUMS.txt))
fi
if [[ -f "${INPUT_DIR}/spx_v23_1968g_to_33g.tar.gz" && ! -d "${BUNDLE_EXTRACT}" ]]; then
  run mkdir -p "${WORK_DIR}/bundles"
  run tar -xzf "${INPUT_DIR}/spx_v23_1968g_to_33g.tar.gz" -C "${WORK_DIR}/bundles"
fi

run "${CLI}" info
for map in superphenix_919.json superphenix_919_c1d.json superphenix_919_nominal.json; do
  if [[ -f "${INPUT_DIR}/${map}" ]]; then
    run "${CLI}" inspect-core-map "${INPUT_DIR}/${map}"
  fi
done
if [[ -d "${BUNDLE_EXTRACT}" || "${DRY_RUN}" -eq 1 ]]; then
  run "${CLI}" inspect-bundle "${BUNDLE_EXTRACT}"
fi

run make -C "${WORK_DIR}/atome-results" check-spx-model
run "${BENCH}" dump-oracle "${OUT_DIR}/cpu/cpu_oracle"

if [[ "${DRY_RUN}" -eq 0 ]]; then
  {
    echo "report_id=superphenix-multiphysics-report"
    echo "mode=cpu"
    echo "software_tag=${ATOME_TAG}"
    echo "timestamp_utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "host=$(uname -srm)"
  } > "${OUT_DIR}/cpu/PROVENANCE.txt"
  (cd "${OUT_DIR}/cpu" && find . -type f ! -name SHA256SUMS.txt | sort | xargs shasum -a 256 > SHA256SUMS.txt)
fi
echo "[run_cpu] DONE -> ${OUT_DIR}/cpu"
