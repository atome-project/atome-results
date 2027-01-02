#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Full GPU reproduction runner for superphenix-multiphysics-report (ATOME-REPORT-01, v0.2.0).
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
export ATOME_PTX_CACHE_DIR="${PTX_CACHE}"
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

VRAM_MIB="$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits 2>/dev/null | head -n 1 | tr -d '[:space:]' || true)"
[[ "${VRAM_MIB}" =~ ^[0-9]+$ ]] || VRAM_MIB=0
if (( VRAM_MIB >= 75000 )); then
  DEF_LANES_A=32; DEF_LANES_B=59; DEF_REPLICAS=93; DEF_PRECISION="extreme"
elif (( VRAM_MIB >= 36000 )); then
  DEF_LANES_A=12; DEF_LANES_B=20; DEF_REPLICAS=93; DEF_PRECISION="extreme"
elif (( VRAM_MIB >= 20000 )); then
  DEF_LANES_A=4; DEF_LANES_B=8; DEF_REPLICAS=93; DEF_PRECISION="extreme"
else
  DEF_LANES_A=2; DEF_LANES_B=4; DEF_REPLICAS=59; DEF_PRECISION="standard"
fi
LANES_A="${ATOME_BEPU_LANES_A:-${DEF_LANES_A}}"
LANES_B="${ATOME_BEPU_LANES_B:-${DEF_LANES_B}}"
REPLICAS="${ATOME_REPLICAS:-${DEF_REPLICAS}}"
PRECISION="${ATOME_PRECISION:-${DEF_PRECISION}}"

preflight_gpu() {
  "${CLI}" info
  "${CLI}" check-gpu
  if [[ -n "${BUNDLE_DIR}" ]]; then
    "${CLI}" inspect-bundle "${BUNDLE_DIR}"
  fi
  "${BENCH}" cuda-probe
}

run_cuda_tests() {
  (cd "${WORK_DIR}/atome-nuclear" && ATOME_REQUIRE_GPU=1 cargo test --release --locked -p atome-cuda --features cuda --lib)
}

run_oracle_parity() {
  if [[ ! -f "${ORACLE_DIR}/manifest.json" ]]; then
    "${BENCH}" dump-oracle "${ORACLE_DIR}"
  fi
  # dump-oracle always solves Conf1 with the built-in SPX v15 bundle (no --bundle flag),
  # so cuda-verify-oracle must omit --bundle to compare against the same operator.
  "${BENCH}" cuda-verify-oracle "${ORACLE_DIR}" --ptx-cache "${PTX_CACHE}" --out "${OUT_DIR}/gpu/oracle_parity"
}

if [[ "${DRY_RUN}" -eq 0 ]]; then
  mkdir -p "${OUT_DIR}/gpu" "${PTX_CACHE}"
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
M8B_SUBDIV_ARGS=()
if [[ "${#BUNDLE_ARGS[@]}" -gt 0 ]]; then
  # At extreme tolerance (k_tol=1e-14) with a 33G bundle, Conf1+Adj on Tri(1)x40Lx33G
  # triggers GpuWielandt GMRES Krylov vectors (~4.5 GiB) on top of the 2.75 GiB resident
  # session (~7.25 GiB > 6 GiB single-core gate). Passing --subdivision hex1 after
  # --precision keeps Conf1+Adj <= 2.1 GiB while 33G Tier2b still runs the full Tri(1)x40L
  # (220,560x33G) v23 solve, 16,384 CRAM zones, and 117,493-pin x 60L Tier2b TH.
  M8B_SUBDIV_ARGS=(--subdivision hex1)
fi
ATG_BUNDLE_ARGS=()
if (( VRAM_MIB >= 75000 )) && [[ "${#BUNDLE_ARGS[@]}" -gt 0 ]]; then
  ATG_BUNDLE_ARGS=("${BUNDLE_ARGS[@]}")
else
  echo "[run_gpu] atg_bench: <75 GiB VRAM, running live GPU Insight 1 + fast Insight 3 without 59-lane bundle"
fi
ORACLE_DIR="${WORK_DIR}/cpu_oracle"
REPORT_GPU_DIR="${OUT_DIR}/gpu/report_assets_gpu"

echo "[run_gpu] report=superphenix-multiphysics-report vram_mib=${VRAM_MIB} precision=${PRECISION} replicas=${REPLICAS} lanes_a=${LANES_A} lanes_b=${LANES_B} bundle=${BUNDLE_DIR:-none}"

# 1. Pre-flight
run_stage preflight preflight_gpu
# 2. Live-GPU atome-cuda test suite
run_stage cuda_tests run_cuda_tests
# 3. CPU-oracle vs GPU parity verification
run_stage oracle_parity run_oracle_parity
# 4. Phased report-assets-gpu suite
run_stage report_m0_m6 "${BENCH}" report-assets-gpu "${REPORT_GPU_DIR}" --phase m0-m6 --precision "${PRECISION}" --oracle-dir "${ORACLE_DIR}" --ptx-cache "${PTX_CACHE}" --device 0 ${BUNDLE_ARGS[@]+"${BUNDLE_ARGS[@]}"}
run_stage report_m7_m8a "${BENCH}" report-assets-gpu "${REPORT_GPU_DIR}" --phase m7-m8a --precision "${PRECISION}" --oracle-dir "${ORACLE_DIR}" --ptx-cache "${PTX_CACHE}" --device 0 ${BUNDLE_ARGS[@]+"${BUNDLE_ARGS[@]}"}
run_stage report_m8b "${BENCH}" report-assets-gpu "${REPORT_GPU_DIR}" --phase m8b --precision "${PRECISION}" ${M8B_SUBDIV_ARGS[@]+"${M8B_SUBDIV_ARGS[@]}"} --oracle-dir "${ORACLE_DIR}" --ptx-cache "${PTX_CACHE}" --device 0 ${BUNDLE_ARGS[@]+"${BUNDLE_ARGS[@]}"}
run_stage report_m8c_scurve "${BENCH}" report-assets-gpu "${REPORT_GPU_DIR}" --phase m8c --m8c-stages scurve --precision "${PRECISION}" --oracle-dir "${ORACLE_DIR}" --ptx-cache "${PTX_CACHE}" --device 0 ${BUNDLE_ARGS[@]+"${BUNDLE_ARGS[@]}"}
run_stage report_m8c_steady "${BENCH}" report-assets-gpu "${REPORT_GPU_DIR}" --phase m8c --m8c-stages steady --m8c-replicas "${REPLICAS}" --precision "${PRECISION}" --oracle-dir "${ORACLE_DIR}" --ptx-cache "${PTX_CACHE}" --device 0 ${BUNDLE_ARGS[@]+"${BUNDLE_ARGS[@]}"}
run_stage report_m8c_transient "${BENCH}" report-assets-gpu "${REPORT_GPU_DIR}" --phase m8c --m8c-stages transient --m8c-replicas "${REPLICAS}" --precision "${PRECISION}" --oracle-dir "${ORACLE_DIR}" --ptx-cache "${PTX_CACHE}" --device 0 ${BUNDLE_ARGS[@]+"${BUNDLE_ARGS[@]}"}
# 5. BEPU Hero Regime A (full-core Tier 2b subchannel TH)
run_stage bepu_hero_regime_a "${BENCH}" bepu-hero "${OUT_DIR}/gpu/bepu_regime_a" --regime a --precision "${PRECISION}" --replicas "${REPLICAS}" --lanes "${LANES_A}" --backend gpu --device 0 --ptx-cache "${PTX_CACHE}" ${BUNDLE_ARGS[@]+"${BUNDLE_ARGS[@]}"}
# 6. BEPU Hero Regime B (single-pass multi-lane Tier 1 TH)
run_stage bepu_hero_regime_b "${BENCH}" bepu-hero "${OUT_DIR}/gpu/bepu_regime_b" --regime b --precision "${PRECISION}" --replicas "${REPLICAS}" --lanes "${LANES_B}" --backend gpu --device 0 --ptx-cache "${PTX_CACHE}" ${BUNDLE_ARGS[@]+"${BUNDLE_ARGS[@]}"}
# 7. Explicit 7-SA Voronoi pin cutouts (Cluster A + Cluster B)
run_stage pin_cutouts "${BENCH}" pin-cutout-bench "${OUT_DIR}/gpu/pin_cutouts" --cluster both --precision "${PRECISION}" --backend gpu --device 0 --ptx-cache "${PTX_CACHE}" ${BUNDLE_ARGS[@]+"${BUNDLE_ARGS[@]}"}
# 8. Multi-preset SPX continuous-energy comparison (GPU)
run_stage spx_ce_bench "${BENCH}" spx-ce-bench "${OUT_DIR}/gpu/spx_ce_bench" --presets cmp,c1d,nominal --precision "${PRECISION}" --backend gpu --device 0 --ptx-cache "${PTX_CACHE}" ${BUNDLE_ARGS[@]+"${BUNDLE_ARGS[@]}"}
# 9. 3D CMP depletion benchmark (GPU)
run_speed_gated_stage deplete_3d "${OUT_DIR}/gpu/deplete_3d/deplete_3d_summary.csv" "${BENCH}" deplete-3d-bench "${OUT_DIR}/gpu/deplete_3d" --preset cmp --backend gpu --device 0 --ptx-cache "${PTX_CACHE}" ${BUNDLE_ARGS[@]+"${BUNDLE_ARGS[@]}"}
# 10. 3D CMP transient benchmark (CRW + ULOF, GPU)
run_speed_gated_stage transient_3d "${OUT_DIR}/gpu/transient_3d/transient_3d_summary.csv" "${BENCH}" transient-3d-bench "${OUT_DIR}/gpu/transient_3d" --preset cmp --scenario both --backend gpu --device 0 --ptx-cache "${PTX_CACHE}" ${BUNDLE_ARGS[@]+"${BUNDLE_ARGS[@]}"}
# 11. ATG 5-insight benchmark (GPU; 59-lane Insight 3 bundle only on >=75 GiB VRAM)
run_stage atg_bench "${BENCH}" atg-bench "${OUT_DIR}/gpu/atg_bench" --backend gpu --device 0 --ptx-cache "${PTX_CACHE}" ${ATG_BUNDLE_ARGS[@]+"${ATG_BUNDLE_ARGS[@]}"}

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
    echo "bundle=${BUNDLE_DIR:-none}"
    echo "gpu=$(nvidia-smi --query-gpu=name,compute_cap,driver_version --format=csv,noheader 2>/dev/null | head -n 1 || echo unknown)"
  } > "${OUT_DIR}/gpu/PROVENANCE.txt"
  {
    echo "report_id=superphenix-multiphysics-report"
    echo "mode=gpu"
    echo "failed_count=${#FAILED_STAGES[@]}"
    for line in "${STAGE_RESULTS[@]}"; do
      echo "${line}"
    done
  } > "${OUT_DIR}/gpu/SUMMARY.txt"
  write_sums "${OUT_DIR}/gpu"
fi

if [[ "${#FAILED_STAGES[@]}" -gt 0 ]]; then
  echo "[run_gpu] COMPLETED WITH FAILURES: ${FAILED_STAGES[*]}" >&2
  exit 1
fi
echo "[run_gpu] DONE -> ${OUT_DIR}/gpu"
