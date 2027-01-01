#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# GPU reproduction runner for superphenix-multiphysics-report (ATOME-REPORT-01, v0.2.0).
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
  echo "Usage: INPUT_DIR=./inputs OUT_DIR=./results bash run_gpu.sh [--dry-run]"
  exit 0
fi

WORK_DIR="${ATOME_WORK_DIR:-${PWD}/atome_work}"
INPUT_DIR="${INPUT_DIR:-${PWD}/inputs}"
OUT_DIR="${OUT_DIR:-${PWD}/results}"
ATOME_TAG="${ATOME_TAG:-v0.2.0}"
PTX_CACHE="${ATOME_PTX_CACHE_DIR:-${WORK_DIR}/ptx_cache}"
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

VRAM_MIB="$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits 2>/dev/null | head -n 1 | tr -d '[:space:]' || true)"
[[ "${VRAM_MIB}" =~ ^[0-9]+$ ]] || VRAM_MIB=0
if (( VRAM_MIB >= 75000 )); then
  DEF_LANES_A=32; DEF_LANES_B=59; DEF_REPLICAS=93; DEF_PRECISION="extreme"
elif (( VRAM_MIB >= 36000 )); then
  DEF_LANES_A=12; DEF_LANES_B=20; DEF_REPLICAS=93; DEF_PRECISION="extreme"
elif (( VRAM_MIB >= 20000 )); then
  DEF_LANES_A=4; DEF_LANES_B=8; DEF_REPLICAS=93; DEF_PRECISION="extreme"
else
  DEF_LANES_A=2; DEF_LANES_B=4; DEF_REPLICAS=59; DEF_PRECISION="ultra"
fi
LANES_A="${ATOME_BEPU_LANES_A:-${DEF_LANES_A}}"
LANES_B="${ATOME_BEPU_LANES_B:-${DEF_LANES_B}}"
REPLICAS="${ATOME_REPLICAS:-${DEF_REPLICAS}}"
PRECISION="${ATOME_PRECISION:-${DEF_PRECISION}}"
echo "[run_gpu] vram_mib=${VRAM_MIB} precision=${PRECISION} replicas=${REPLICAS} lanes_a=${LANES_A} lanes_b=${LANES_B}"

run mkdir -p "${OUT_DIR}/gpu" "${PTX_CACHE}"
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
run "${CLI}" check-gpu
if [[ -n "${BUNDLE_DIR}" ]]; then
  run "${CLI}" inspect-bundle "${BUNDLE_DIR}"
elif [[ "${DRY_RUN}" -eq 1 ]]; then
  run "${CLI}" inspect-bundle "${BUNDLE_EXTRACT_ROOT}"
fi

ORACLE_DIR="${WORK_DIR}/cpu_oracle"
if [[ ! -f "${ORACLE_DIR}/manifest.json" ]]; then
  run "${BENCH}" dump-oracle "${ORACLE_DIR}"
fi
run "${BENCH}" cuda-verify-oracle "${ORACLE_DIR}" --ptx-cache "${PTX_CACHE}" --out "${OUT_DIR}/gpu/oracle_parity"
if [[ -n "${BUNDLE_DIR}" || "${DRY_RUN}" -eq 1 ]]; then
  TARGET_BUNDLE="${BUNDLE_DIR:-${BUNDLE_EXTRACT_ROOT}}"
  run "${BENCH}" bepu-hero "${OUT_DIR}/gpu/bepu_regime_a" --regime a --precision "${PRECISION}" --replicas "${REPLICAS}" --lanes "${LANES_A}" --backend gpu --device 0 --ptx-cache "${PTX_CACHE}" --bundle "${TARGET_BUNDLE}"
  run "${BENCH}" bepu-hero "${OUT_DIR}/gpu/bepu_regime_b" --regime b --precision "${PRECISION}" --replicas "${REPLICAS}" --lanes "${LANES_B}" --backend gpu --device 0 --ptx-cache "${PTX_CACHE}" --bundle "${TARGET_BUNDLE}"
fi

if [[ "${DRY_RUN}" -eq 0 ]]; then
  {
    echo "report_id=superphenix-multiphysics-report"
    echo "mode=gpu"
    echo "software_tag=${ATOME_TAG}"
    echo "timestamp_utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "vram_mib=${VRAM_MIB}"
    echo "precision=${PRECISION}"
    echo "replicas=${REPLICAS}"
    echo "lanes_a=${LANES_A}"
    echo "lanes_b=${LANES_B}"
    echo "gpu=$(nvidia-smi --query-gpu=name,compute_cap,driver_version --format=csv,noheader 2>/dev/null | head -n 1 || echo unknown)"
  } > "${OUT_DIR}/gpu/PROVENANCE.txt"
  write_sums "${OUT_DIR}/gpu"
fi
echo "[run_gpu] DONE -> ${OUT_DIR}/gpu"
