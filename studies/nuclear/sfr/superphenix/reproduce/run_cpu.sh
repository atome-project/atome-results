#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# CPU reproduction runner for superphenix-multiphysics-report (ATOME-REPORT-01, v0.2.0).
set -euo pipefail

export PATH="${HOME}/.cargo/bin:${PATH}"
export RUSTUP_TOOLCHAIN="${RUSTUP_TOOLCHAIN:-stable}"
if [[ "$(uname -s)" == "Linux" && -f "/usr/include/hdf5/serial/hdf5.h" ]]; then
  export CPATH="/usr/include/hdf5/serial${CPATH:+:${CPATH}}"
  export LIBRARY_PATH="/usr/lib/x86_64-linux-gnu/hdf5/serial${LIBRARY_PATH:+:${LIBRARY_PATH}}"
fi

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
CLI="${CARGO_TARGET_DIR:-${WORK_DIR}/atome-nuclear/target}/release/atome-cli"
BENCH="${CARGO_TARGET_DIR:-${WORK_DIR}/atome-results/target}/release/atome-sfr-bench"

run() {
  if [[ "${DRY_RUN}" -eq 1 ]]; then printf '[dry-run] %s\n' "$*"; else "$@"; fi
}

verify_sums() {
  local dir="$1"
  if command -v sha256sum >/dev/null 2>&1; then
    (cd "${dir}" && sha256sum -c SHA256SUMS.txt)
  else
    (cd "${dir}" && shasum -a 256 -c SHA256SUMS.txt)
  fi
}

write_sums() {
  local dir="$1"
  if command -v sha256sum >/dev/null 2>&1; then
    (cd "${dir}" && find . -type f ! -name SHA256SUMS.txt | sort | xargs sha256sum > SHA256SUMS.txt)
  else
    (cd "${dir}" && find . -type f ! -name SHA256SUMS.txt | sort | xargs shasum -a 256 > SHA256SUMS.txt)
  fi
}

resolve_bundle_dir() {
  local extract_root="$1"
  local manifest
  manifest="$(find "${extract_root}" -maxdepth 4 -name manifest.json -print 2>/dev/null | head -n 1 || true)"
  if [[ -n "${manifest}" ]]; then
    dirname "${manifest}"
  fi
}

run mkdir -p "${OUT_DIR}/cpu"
BUNDLE_EXTRACT_ROOT="${WORK_DIR}/bundles/spx_v23_1968g_to_33g_extract"

if [[ "${DRY_RUN}" -eq 0 && -f "${INPUT_DIR}/SHA256SUMS.txt" ]]; then
  verify_sums "${INPUT_DIR}"
fi
if [[ -f "${INPUT_DIR}/spx_v23_1968g_to_33g.tar.gz" ]]; then
  if [[ -z "$(resolve_bundle_dir "${BUNDLE_EXTRACT_ROOT}")" ]]; then
    run mkdir -p "${BUNDLE_EXTRACT_ROOT}"
    run tar -xzf "${INPUT_DIR}/spx_v23_1968g_to_33g.tar.gz" -C "${BUNDLE_EXTRACT_ROOT}"
  fi
fi
BUNDLE_DIR="$(resolve_bundle_dir "${BUNDLE_EXTRACT_ROOT}")"

run "${CLI}" info
for map in superphenix_919.json superphenix_919_c1d.json superphenix_919_nominal.json; do
  if [[ -f "${INPUT_DIR}/${map}" ]]; then
    run "${CLI}" inspect-core-map "${INPUT_DIR}/${map}"
  fi
done
if [[ -n "${BUNDLE_DIR}" ]]; then
  run "${CLI}" inspect-bundle "${BUNDLE_DIR}"
elif [[ "${DRY_RUN}" -eq 1 ]]; then
  run "${CLI}" inspect-bundle "${BUNDLE_EXTRACT_ROOT}"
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
  write_sums "${OUT_DIR}/cpu"
fi
echo "[run_cpu] DONE -> ${OUT_DIR}/cpu"
