#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Full CPU reproduction runner for superphenix-multiphysics-report (ATOME-REPORT-01, v0.2.0).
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
PRECISION="${ATOME_PRECISION:-standard}"
REPLICAS="${ATOME_REPLICAS:-93}"
CLI="${CARGO_TARGET_DIR:-${WORK_DIR}/atome-nuclear/target}/release/atome-cli"
BENCH="${CARGO_TARGET_DIR:-${WORK_DIR}/atome-results/target}/release/atome-sfr-bench"

STAGE_RESULTS=()
FAILED_STAGES=()

run_stage() {
  local label="$1"
  shift
  if [[ "${DRY_RUN}" -eq 1 ]]; then
    printf '[dry-run][%s] %s\n' "${label}" "$*"
    STAGE_RESULTS+=("${label}: DRY_RUN")
    return 0
  fi
  local t0="${SECONDS}"
  echo "=== [stage] START ${label} ==="
  if "$@"; then
    local dt=$((SECONDS - t0))
    echo "=== [stage] PASS ${label} (${dt}s) ==="
    STAGE_RESULTS+=("${label}: PASS (${dt}s)")
  else
    local rc=$?
    local dt=$((SECONDS - t0))
    echo "=== [stage] FAIL ${label} (exit ${rc}, ${dt}s) ===" >&2
    STAGE_RESULTS+=("${label}: FAIL (exit ${rc}, ${dt}s)")
    FAILED_STAGES+=("${label}")
  fi
}

run_speed_gated_stage() {
  local label="$1"
  local expected_csv="$2"
  shift 2
  if [[ "${DRY_RUN}" -eq 1 ]]; then
    printf '[dry-run][%s] %s\n' "${label}" "$*"
    STAGE_RESULTS+=("${label}: DRY_RUN")
    return 0
  fi
  local t0="${SECONDS}"
  echo "=== [stage] START ${label} ==="
  local rc=0
  if "$@"; then
    local dt=$((SECONDS - t0))
    echo "=== [stage] PASS ${label} (${dt}s) ==="
    STAGE_RESULTS+=("${label}: PASS (${dt}s)")
  else
    rc=$?
    local dt=$((SECONDS - t0))
    if [[ "${rc}" -eq 3 && -s "${expected_csv}" ]]; then
      echo "=== [stage] PASS ${label} (${dt}s; physics complete, hardware speed gate not met on this host) ==="
      STAGE_RESULTS+=("${label}: PASS_PHYSICS_SLOW (${dt}s)")
    else
      echo "=== [stage] FAIL ${label} (exit ${rc}, ${dt}s) ===" >&2
      STAGE_RESULTS+=("${label}: FAIL (exit ${rc}, ${dt}s)")
      FAILED_STAGES+=("${label}")
    fi
  fi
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
  (
    cd "${dir}"
    local files=()
    while IFS= read -r f; do
      files+=("${f}")
    done < <(find . -type f ! -name SHA256SUMS.txt | sort)
    if [[ "${#files[@]}" -eq 0 ]]; then
      : > SHA256SUMS.txt
    elif command -v sha256sum >/dev/null 2>&1; then
      sha256sum "${files[@]}" > SHA256SUMS.txt
    else
      shasum -a 256 "${files[@]}" > SHA256SUMS.txt
    fi
  )
}

resolve_bundle_dir() {
  local extract_root="$1"
  local manifest
  manifest="$(find "${extract_root}" -maxdepth 4 -name manifest.json -print 2>/dev/null | head -n 1 || true)"
  if [[ -n "${manifest}" ]]; then
    dirname "${manifest}"
  fi
}

extract_bundle_if_present() {
  local tarball="$1"
  local extract_root="$2"
  if [[ -f "${tarball}" && -z "$(resolve_bundle_dir "${extract_root}")" ]]; then
    if [[ "${DRY_RUN}" -eq 1 ]]; then
      printf '[dry-run] tar -xzf %s -C %s\n' "${tarball}" "${extract_root}"
    else
      mkdir -p "${extract_root}"
      tar -xzf "${tarball}" -C "${extract_root}"
    fi
  fi
}

preflight_cpu() {
  "${CLI}" info
  local map
  for map in superphenix_919.json superphenix_919_c1d.json superphenix_919_nominal.json; do
    if [[ -f "${INPUT_DIR}/${map}" ]]; then
      "${CLI}" inspect-core-map "${INPUT_DIR}/${map}"
    fi
  done
  if [[ -n "${BUNDLE_DIR}" ]]; then
    "${CLI}" inspect-bundle "${BUNDLE_DIR}"
  fi
  make -C "${WORK_DIR}/atome-results" check-spx-model
}

if [[ "${DRY_RUN}" -eq 0 ]]; then
  mkdir -p "${OUT_DIR}/cpu"
  if [[ -f "${INPUT_DIR}/SHA256SUMS.txt" ]]; then
    verify_sums "${INPUT_DIR}"
  fi
fi

BUNDLE_EXTRACT_ROOT="${WORK_DIR}/bundles/spx_v23_1968g_to_33g_extract"
extract_bundle_if_present "${INPUT_DIR}/spx_v23_1968g_to_33g.tar.gz" "${BUNDLE_EXTRACT_ROOT}"
extract_bundle_if_present "${INPUT_DIR}/spx_jeff33_native_v20.tar.gz" "${WORK_DIR}/bundles/spx_jeff33_native_v20_extract"
BUNDLE_DIR="$(resolve_bundle_dir "${BUNDLE_EXTRACT_ROOT}")"
BUNDLE_ARGS=()
if [[ -n "${BUNDLE_DIR}" ]]; then
  BUNDLE_ARGS=(--bundle "${BUNDLE_DIR}")
fi

echo "[run_cpu] report=superphenix-multiphysics-report precision=${PRECISION} replicas=${REPLICAS} bundle=${BUNDLE_DIR:-none}"

# 1. Pre-flight
run_stage preflight preflight_cpu
# 2. Deterministic CPU oracle fixtures
run_stage dump_oracle "${BENCH}" dump-oracle "${OUT_DIR}/cpu/cpu_oracle"
# 3. Full CPU report-assets suite (m0_m1, viz, eigen, deplete, th, transient, kgh, m7a, m7b)
run_stage report_assets "${BENCH}" report-assets "${OUT_DIR}/cpu/report_assets" --precision "${PRECISION}"
# 4. 546-subchannel wire-wrap mixing benchmark
run_stage subchannel_bench "${BENCH}" subchannel-bench "${OUT_DIR}/cpu/subchannel" --precision "${PRECISION}"
# 5. Multi-preset SPX continuous-energy comparison (CPU)
run_stage spx_ce_bench "${BENCH}" spx-ce-bench "${OUT_DIR}/cpu/spx_ce_bench" --presets cmp,c1d,nominal --precision "${PRECISION}" --backend cpu ${BUNDLE_ARGS[@]+"${BUNDLE_ARGS[@]}"}
# 6. B4C heterogeneous SPH self-shielding closure
run_stage spx_het_sph "${BENCH}" spx-het-sph "${OUT_DIR}/cpu/spx_het_sph"
# 7. 93-replica transient BEPU envelopes (CRW + ULOF)
run_stage bepu_transient "${BENCH}" bepu-bench "${OUT_DIR}/cpu/bepu_transient" --precision "${PRECISION}" --stages transient --replicas "${REPLICAS}" --backend cpu ${BUNDLE_ARGS[@]+"${BUNDLE_ARGS[@]}"}
# 8. 3D CMP depletion benchmark
run_speed_gated_stage deplete_3d "${OUT_DIR}/cpu/deplete_3d/deplete_3d_summary.csv" "${BENCH}" deplete-3d-bench "${OUT_DIR}/cpu/deplete_3d" --preset cmp --backend cpu ${BUNDLE_ARGS[@]+"${BUNDLE_ARGS[@]}"}
# 9. 3D CMP transient benchmark (CRW + ULOF)
run_speed_gated_stage transient_3d "${OUT_DIR}/cpu/transient_3d/transient_3d_summary.csv" "${BENCH}" transient-3d-bench "${OUT_DIR}/cpu/transient_3d" --preset cmp --scenario both --backend cpu ${BUNDLE_ARGS[@]+"${BUNDLE_ARGS[@]}"}
# 10. ATG 5-insight benchmark (CPU fast mode: avoids 59-lane ~62 GiB Regime B OOM)
run_stage atg_bench "${BENCH}" atg-bench "${OUT_DIR}/cpu/atg_bench" --backend cpu --fast

if [[ "${DRY_RUN}" -eq 0 ]]; then
  {
    echo "report_id=superphenix-multiphysics-report"
    echo "mode=cpu"
    echo "software_tag=${ATOME_TAG}"
    echo "precision=${PRECISION}"
    echo "replicas=${REPLICAS}"
    echo "bundle=${BUNDLE_DIR:-none}"
    echo "timestamp_utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "host=$(uname -srm)"
  } > "${OUT_DIR}/cpu/PROVENANCE.txt"
  {
    echo "report_id=superphenix-multiphysics-report"
    echo "mode=cpu"
    echo "failed_count=${#FAILED_STAGES[@]}"
    for line in "${STAGE_RESULTS[@]}"; do
      echo "${line}"
    done
  } > "${OUT_DIR}/cpu/SUMMARY.txt"
  write_sums "${OUT_DIR}/cpu"
fi

if [[ "${#FAILED_STAGES[@]}" -gt 0 ]]; then
  echo "[run_cpu] COMPLETED WITH FAILURES: ${FAILED_STAGES[*]}" >&2
  exit 1
fi
echo "[run_cpu] DONE -> ${OUT_DIR}/cpu"
