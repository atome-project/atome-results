#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Automated multi-repo SQA & benchmark gate scorecard.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
# shellcheck source=scripts/lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"
atome_resolve_repos "${REPO_ROOT}"
cd "${REPO_ROOT}"

STRICT_EXTERNAL=0
for arg in "$@"; do
  case "$arg" in
    --strict-external) STRICT_EXTERNAL=1 ;;
    -h|--help)
      echo "usage: scripts/check_validation_scorecard.sh [--strict-external]"
      exit 0
      ;;
    *)
      echo "error: unknown option '$arg'" >&2
      exit 2
      ;;
  esac
done

PASS_CNT=0
FAIL_CNT=0
G4_RERUN_CNT=0
EXT_CNT=0
DEFER_CNT=0

row() {
  local status="$1" gate="$2" detail="$3"
  printf "[%-12s] %-38s %s\n" "$status" "$gate" "$detail"
  case "$status" in
    PASS) PASS_CNT=$((PASS_CNT + 1)) ;;
    FAIL) FAIL_CNT=$((FAIL_CNT + 1)) ;;
    G4-RERUN) G4_RERUN_CNT=$((G4_RERUN_CNT + 1)) ;;
    EXTERNAL) EXT_CNT=$((EXT_CNT + 1)) ;;
    DEFERRED) DEFER_CNT=$((DEFER_CNT + 1)) ;;
  esac
}

echo "================================================================================"
echo "ATOME Multi-Repo SQA & Benchmark Gate Scorecard"
echo "================================================================================"

# 1. Creusot proof files (atome-core + atome-nuclear, Creusot 0.16.0 why3find.proofs/)
core_proofs="$(find "${ATOME_CORE_DIR}/why3find.proofs" -maxdepth 1 -name '*.json' 2>/dev/null | wc -l | tr -d ' ')"
nuc_proofs="$(find "${ATOME_NUCLEAR_DIR}/why3find.proofs" -maxdepth 1 -name '*.json' 2>/dev/null | wc -l | tr -d ' ')"
proof_cnt="$((core_proofs + nuc_proofs))"
if [ "$proof_cnt" -ge 344 ]; then
  row PASS "Creusot proofs" "${proof_cnt} proof files (${core_proofs} core + ${nuc_proofs} nuclear)"
else
  row FAIL "Creusot proofs" "${proof_cnt} proof files (< 344)"
fi

# 2. Kani harnesses (atome-core + atome-nuclear)
core_kani="$( (grep -rn '#\[kani::proof\]' "${ATOME_CORE_DIR}/crates/atome-kernel/src" 2>/dev/null || true) | wc -l | tr -d ' ')"
nuc_kani="$( (grep -rn '#\[kani::proof\]' "${ATOME_NUCLEAR_DIR}/crates/atome-nuclear-kernel/src" "${ATOME_NUCLEAR_DIR}/crates/atome-data/src" "${ATOME_NUCLEAR_DIR}/crates/atome-continuous-mc/src" 2>/dev/null || true) | wc -l | tr -d ' ')"
kani_cnt="$((core_kani + nuc_kani))"
if [ "$kani_cnt" -ge 52 ]; then
  row PASS "Kani symbolic f64 harnesses" "${kani_cnt} harnesses (${core_kani} core + ${nuc_kani} nuclear)"
else
  row FAIL "Kani symbolic f64 harnesses" "${kani_cnt} harnesses (< 52)"
fi

# 3. CheckedLaunch 100% routing (atome-nuclear/crates/atome-cuda)
cl_cnt="$( (grep -rn 'CheckedLaunch::new' "${ATOME_CUDA_DIR}/src" 2>/dev/null || true) | wc -l | tr -d ' ')"
sig_cnt="$( (grep -rn 'KernelSig {' "${ATOME_CUDA_DIR}/src/launch.rs" 2>/dev/null || true) | wc -l | tr -d ' ')"
raw_cnt="$( (grep -rn 'launch_builder' "${ATOME_CUDA_DIR}/src" 2>/dev/null || true) | { grep -v 'launch.rs:' || true; } | wc -l | tr -d ' ')"
if [ "$cl_cnt" -ge 104 ] && [ "$sig_cnt" -ge 70 ] && [ "$raw_cnt" -eq 0 ]; then
  row PASS "CUDA CheckedLaunch routing" "${cl_cnt}/${cl_cnt} sites, ${sig_cnt} KernelSig, ${raw_cnt} raw"
else
  row FAIL "CUDA CheckedLaunch routing" "${cl_cnt} sites, ${sig_cnt} KernelSig, ${raw_cnt} raw"
fi

# 4. Structural style checkers (atome-core + atome-nuclear)
if core_style="$("${ATOME_CORE_DIR}/scripts/check_rust_style.sh" 2>&1)"; then
  row PASS "atome-core Rust 90-col style" "$(echo "$core_style" | tail -n 1)"
else
  row FAIL "atome-core Rust 90-col style" "$(echo "$core_style" | tail -n 1)"
fi
if nuc_style="$("${ATOME_NUCLEAR_DIR}/scripts/check_rust_style.sh" 2>&1)"; then
  row PASS "atome-nuclear Rust 90-col style" "$(echo "$nuc_style" | tail -n 1)"
else
  row FAIL "atome-nuclear Rust 90-col style" "$(echo "$nuc_style" | tail -n 1)"
fi
if cuda_style="$("${ATOME_NUCLEAR_DIR}/scripts/check_cuda_style.sh" 2>&1)"; then
  row PASS "atome-nuclear CUDA C++20 style" "$(echo "$cuda_style" | tail -n 1)"
else
  row FAIL "atome-nuclear CUDA C++20 style" "$(echo "$cuda_style" | tail -n 1)"
fi

# 5. Live G4 CSV gates under benchmarks/results_gpu/g4/
G4_DIR="benchmarks/results_gpu/g4"
oracle_csv="${G4_DIR}/gpu_oracle_parity.csv"
if [ -f "$oracle_csv" ]; then
  oracle_chk="$(awk -F, 'NR>1 && NF>=5 {tot++; if ($5 == "true" || $5 == "PASS") ok++} END {printf "%d/%d", ok+0, tot+0}' "$oracle_csv")"
  oracle_ok="$(echo "$oracle_chk" | cut -d/ -f1)"
  oracle_tot="$(echo "$oracle_chk" | cut -d/ -f2)"
  if [ "$oracle_tot" -ge 10 ] && [ "$oracle_ok" -eq "$oracle_tot" ]; then
    row PASS "G4 CPU-oracle parity (4 suites)" "${oracle_chk} checks true (${oracle_csv})"
  else
    row FAIL "G4 CPU-oracle parity (4 suites)" "${oracle_chk} checks true (${oracle_csv})"
  fi
else
  row FAIL "G4 CPU-oracle parity (4 suites)" "Missing ${oracle_csv}"
fi

m8b_csv="${G4_DIR}/gpu_core_summary.csv"
if [ -f "$m8b_csv" ]; then
  m8b_res="$(awk -F, '
    $1=="spx33g_wall_s"{w=$2+0}
    $1=="spx33g_vram_mib"{v=$2+0}
    $1=="peak_vram_mib" && v==0{v=$2+0}
    END {
      if (w>0 && w<=1.00 && v>0 && v<=6144) printf "PASS|%.4fs, %.1f MiB", w, v;
      else printf "FAIL|w=%s, vram=%s", w, v;
    }' "$m8b_csv")"
  row "${m8b_res%%|*}" "G4 33G SP3 (<=1.00s, <=6144 MiB)" "${m8b_res#*|}"
else
  row FAIL "G4 33G SP3 (<=1.00s, <=6144 MiB)" "Missing ${m8b_csv}"
fi

for reg in regime_a regime_b; do
  hcsv="${G4_DIR}/g4_hero/${reg}/g4_hero_telemetry.csv"
  if [ -f "$hcsv" ]; then
    hres="$(awk -F, '
      NR==1 {for (i=1;i<=NF;i++) h[$i]=i; next}
      NR==2 {
        rep=$(h["replicas"])+0
        fail=$(h["failed"])+0
        vgb=$(h["peak_vram_gb"])+0
        ws=$(h["wall_s"])+0
        if (rep==93 && fail==0 && vgb>0 && vgb<80.0)
          printf "PASS|N=%d fail=%d %.2f GB %.1fs", rep, fail, vgb, ws;
        else
          printf "FAIL|N=%d fail=%d %.2f GB %.1fs", rep, fail, vgb, ws;
      }' "$hcsv")"
    row "${hres%%|*}" "G4 Hero ${reg} (N=93, <80 GB)" "${hres#*|}"
  else
    row FAIL "G4 Hero ${reg} (N=93, <80 GB)" "Missing ${hcsv}"
  fi
done

atg_dir="${G4_DIR}/atg_prod_vs_wave4"
if [ -d "$atg_dir" ]; then
  atg_hits="$(find "$atg_dir" -maxdepth 1 -name 'insight*.csv' 2>/dev/null | wc -l | tr -d ' ')"
  if [ "$atg_hits" -ge 5 ]; then
    row PASS "G4 ATG 5-insight CSVs" "${atg_hits} insight CSVs in ${atg_dir}"
  else
    row FAIL "G4 ATG 5-insight CSVs" "Found ${atg_hits}/5 insight CSVs in ${atg_dir}"
  fi
else
  row FAIL "G4 ATG 5-insight CSVs" "Missing ${atg_dir}"
fi

if [ -f "${G4_DIR}/ncu_spmv/ncu_spmv.csv" ] && [ -f "${G4_DIR}/precond_ablation/precond_ablation.csv" ]; then
  row PASS "G4 ncu + f32/f64 ablation CSVs" "Present (ncu_spmv.csv, precond_ablation.csv)"
else
  row FAIL "G4 ncu + f32/f64 ablation CSVs" "One or both CSVs missing"
fi

# 5a. Locked Apple M2 CPU Pass 3 PMU regression thresholds
cpu_pmu_csv="${REPO_ROOT}/benchmarks/results_cpu/apple_m2/pmu/cpu_pmu_counters.csv"
if cpu_pmu_res="$(python3 "${SCRIPT_DIR}/check_cpu_pmu_thresholds.py" --csv "${cpu_pmu_csv}" 2>&1)"; then
  row PASS "CPU PMU Pass 3 thresholds" "$(echo "$cpu_pmu_res" | tail -n 1)"
else
  row FAIL "CPU PMU Pass 3 thresholds" "$(echo "$cpu_pmu_res" | tail -n 1)"
fi

# 5b. Astrophysics (atome-astro + studies/astro/)
astro_proofs="$(find "${ATOME_ASTRO_DIR}/why3find.proofs" -maxdepth 1 -name '*.json' 2>/dev/null | wc -l | tr -d ' ')"
astro_kani="$( (grep -rn '#\[kani::proof\]' "${ATOME_ASTRO_DIR}/crates" 2>/dev/null || true) | wc -l | tr -d ' ')"
astro_rocq="$(find "${ATOME_ASTRO_DIR}/rocq" -maxdepth 2 -name '*.v' 2>/dev/null | wc -l | tr -d ' ')"
if [ "$astro_proofs" -ge 22 ] && [ "$astro_kani" -ge 26 ] && [ "$astro_rocq" -ge 8 ]; then
  row PASS "atome-astro proofs (L1/L2/L3)" "${astro_rocq} Rocq, ${astro_proofs} Creusot, ${astro_kani} Kani"
else
  row FAIL "atome-astro proofs (L1/L2/L3)" "${astro_rocq} Rocq, ${astro_proofs} Creusot, ${astro_kani} Kani"
fi
if astro_ax="$("${ATOME_ASTRO_DIR}/scripts/check_rocq_axioms.sh" --strict 2>&1)"; then
  row PASS "atome-astro Rocq strict axioms" "$(echo "$astro_ax" | tail -n 1)"
else
  row FAIL "atome-astro Rocq strict axioms" "$(echo "$astro_ax" | tail -n 1)"
fi
if astro_rstyle="$("${ATOME_ASTRO_DIR}/scripts/check_rust_style.sh" 2>&1)"; then
  row PASS "atome-astro Rust 90-col style" "$(echo "$astro_rstyle" | tail -n 1)"
else
  row FAIL "atome-astro Rust 90-col style" "$(echo "$astro_rstyle" | tail -n 1)"
fi
if astro_cstyle="$("${ATOME_ASTRO_DIR}/scripts/check_cuda_style.sh" 2>&1)"; then
  row PASS "atome-astro CUDA C++20 style" "$(echo "$astro_cstyle" | tail -n 1)"
else
  row FAIL "atome-astro CUDA C++20 style" "$(echo "$astro_cstyle" | tail -n 1)"
fi
if astro_sc="$("${ATOME_ASTRO_DIR}/scripts/check_status_claims.sh" 2>&1)"; then
  row PASS "atome-astro status claims" "$(echo "$astro_sc" | tail -n 1)"
else
  row FAIL "atome-astro status claims" "$(echo "$astro_sc" | tail -n 1)"
fi

for pair in \
  "schwarzschild:studies/astro/black_hole/schwarzschild/results/planck_render:oracle_schwarzschild_shadow.csv" \
  "kerr:studies/astro/black_hole/kerr/results/kerr_a998_planck:oracle_bardeen_shadow.csv" \
  "galaxy:studies/astro/galaxy/results/nbody_renders:oracle_gravity_cdf.csv" \
  "stars:studies/astro/stars/results/track_e_verify:oracle_tov_eos.csv"; do
  name="${pair%%:*}"
  rest="${pair#*:}"
  sdir="${rest%%:*}"
  req="${rest#*:}"
  if [ -f "${sdir}/${req}" ] && [ -f "${sdir}/SHA256SUMS" ]; then
    row PASS "Astro study ${name} oracles" "${sdir}/${req} + SHA256SUMS present"
  else
    row FAIL "Astro study ${name} oracles" "Missing ${sdir}/${req} or SHA256SUMS"
  fi
done

astro_gpu_cert="$(find benchmarks/results_gpu -path '*/astro/cert_summary.csv' 2>/dev/null | head -n 1 || true)"
if [ -n "$astro_gpu_cert" ] && [ -f "$astro_gpu_cert" ]; then
  if ! grep -q ',FAIL,' "$astro_gpu_cert"; then
    row PASS "Astro live-GPU silicon cert" "Verified (${astro_gpu_cert})"
  else
    row FAIL "Astro live-GPU silicon cert" "FAIL row in ${astro_gpu_cert}"
  fi
else
  row EXTERNAL "Astro live-GPU silicon cert" "Ready via atome-astro/scripts/gpu_silicon_cert.sh on Colab A100/L4/G4"
fi

# 5c. Continuous-energy MC study & completed VPS OpenMC 0.15.3 baseline
mc_oracle_dir="studies/nuclear/mc/results/mc_verify"
if [ -f "${mc_oracle_dir}/oracle_mc_cpu_parity.csv" ] && [ -f "${mc_oracle_dir}/SHA256SUMS" ]; then
  row PASS "Continuous-MC study & CPU 0-ULP" "${mc_oracle_dir}/oracle_mc_cpu_parity.csv + SHA256SUMS"
else
  row FAIL "Continuous-MC study & CPU 0-ULP" "Missing ${mc_oracle_dir}/oracle_mc_cpu_parity.csv or SHA256SUMS"
fi

mc_gpu_cert="$(find benchmarks/results_gpu -path '*/mc/cert_summary.csv' 2>/dev/null | head -n 1 || true)"
if [ -n "$mc_gpu_cert" ] && [ -f "$mc_gpu_cert" ]; then
  if ! grep -q ',FAIL,' "$mc_gpu_cert"; then
    row PASS "Continuous-MC live-GPU cert" "Verified (${mc_gpu_cert})"
  else
    row FAIL "Continuous-MC live-GPU cert" "FAIL row in ${mc_gpu_cert}"
  fi
else
  row EXTERNAL "Continuous-MC live-GPU cert" "Ready via atome-nuclear/scripts/mc_gpu_cert.sh on Colab A100/L4/G4"
fi

# 6. External in-flight & post-split items
vps_csv="benchmarks/results_vps_openmc_spx/summary.csv"
if [ -f "$vps_csv" ]; then
  vps_res="$(awk -F, 'NR>1 && NF>=13 {tot++; if ($13=="done") ok++; hist+=$5} END {printf "%d/%d|%.2fB", ok+0, tot+0, hist/1e9}' "$vps_csv")"
  vps_done="${vps_res%%|*}"
  vps_hist="${vps_res#*|}"
  if [ "$vps_done" = "9/9" ]; then
    row PASS "VPS 9-state OpenMC 0.15.3 CE" "${vps_done} states done (${vps_hist} active histories)"
  else
    row EXTERNAL "VPS 9-state OpenMC 0.15.3 CE" "${vps_done} states done (${vps_csv})"
  fi
else
  row FAIL "VPS 9-state OpenMC 0.15.3 CE" "Missing ${vps_csv}"
fi
row EXTERNAL "Hopper H100 sm_90 (80 GB) run" "Pending Colab H100 slot availability"
row DEFERRED "ndgen 150-300 burnup + schema-v21" "Post-split atome-ndgen multi-cycle burnup roadmap"

echo "--------------------------------------------------------------------------------"
printf "SUMMARY: PASS=%d  FAIL=%d  G4-RERUN=%d  EXTERNAL=%d  DEFERRED=%d\n" \
  "$PASS_CNT" "$FAIL_CNT" "$G4_RERUN_CNT" "$EXT_CNT" "$DEFER_CNT"
echo "================================================================================"

if [ "$FAIL_CNT" -gt 0 ]; then
  exit 1
fi
if [ "$STRICT_EXTERNAL" -eq 1 ] && { [ "$G4_RERUN_CNT" -gt 0 ] || [ "$EXT_CNT" -gt 0 ]; }; then
  exit 1
fi
exit 0
