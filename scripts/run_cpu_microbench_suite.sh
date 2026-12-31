#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Ecosystem-wide detailed CPU microbenchmark suite across all 5 Atome compute layers:
#   1. atome-core     (Criterion: csr_transpose, tdma_solve, hex_ring_coords, pav_increasing_f64)
#   2. atome-mc       (mc_cuda_bench host emulation: ParticleBank push/compact, canonical reductions)
#   3. atome-nuclear  (profile kernel Fast/Fine, multiphysics stage profile, continuous-mc scaling & threads, ATG 5-insight CPU)
#   4. atome-ndgen    (OxCaml native: main.exe CLI x7 + peak RSS, bench_ndgen.exe 29 kernels + 1/2/4/8 domain scaling)
#   5. atome-astro    (Black Hole, Galaxy N-body/BH/LBVH/SPH/VolRT, Track E Stars CPU suites)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"
atome_enable_err_trap

RESULTS_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
atome_resolve_repos "${RESULTS_ROOT}"
MC_DIR="${ATOME_MC_DIR:-${ATOME_ORG_DIR}/atome-mc}"

usage() {
  cat <<'EOF'
Usage:
  scripts/run_cpu_microbench_suite.sh [options]

Options:
  --out-dir <dir>   Output directory (default: export/cpu_microbench/<host>_<UTC>)
  --only <layer>    all (default) | core | mc | nuclear | ndgen | astro | pmu
  --skip-build      Skip cargo release builds (reuse existing target/release binaries)
  --skip-pmu        Skip hardware PMU counter capture (xctrace on macOS / perf on Linux)
  --dry-run         Validate paths and print planned commands without executing
  -h, --help        Show this help message
EOF
}

OUT_DIR=""
ONLY="all"
SKIP_BUILD=0
SKIP_PMU=0
DRY_RUN=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --out-dir) [[ $# -ge 2 ]] || { echo "error: --out-dir requires a value" >&2; exit 2; }; OUT_DIR="$2"; shift 2 ;;
    --only) [[ $# -ge 2 ]] || { echo "error: --only requires a value" >&2; exit 2; }; ONLY="$2"; shift 2 ;;
    --skip-build) SKIP_BUILD=1; shift ;;
    --skip-pmu) SKIP_PMU=1; shift ;;
    --dry-run) DRY_RUN=1; shift ;;
    *) echo "error: unknown flag '$1'" >&2; usage >&2; exit 2 ;;
  esac
done

case "${ONLY}" in
  all|core|mc|nuclear|ndgen|astro|pmu) ;;
  *) echo "error: --only must be one of all|core|mc|nuclear|ndgen|astro|pmu" >&2; exit 2 ;;
esac

STAMP="$(date -u +%Y%m%d_%H%M%S)"
HOST_SLUG="$(uname -m | tr '[:upper:]' '[:lower:]')"
if [[ "$(uname -s)" == "Darwin" ]]; then
  CPU_SLUG="$(sysctl -n machdep.cpu.brand_string 2>/dev/null | tr '[:upper:] ' '[:lower:]_' | tr -cd 'a-z0-9_' || echo "${HOST_SLUG}")"
  HOST_SLUG="${CPU_SLUG:-${HOST_SLUG}}"
fi
if [[ -z "${OUT_DIR}" ]]; then
  OUT_DIR="${RESULTS_ROOT}/export/cpu_microbench/${HOST_SLUG}_${STAMP}"
fi
OUT_DIR="$(atome_abs_path "${OUT_DIR}")"

if [[ "${DRY_RUN}" -eq 1 ]]; then
  echo "=== DRY RUN: Atome Full CPU Microbenchmark Suite ==="
  echo "only=${ONLY} skip_build=${SKIP_BUILD} out_dir=${OUT_DIR}"
  echo "repos: core=${ATOME_CORE_DIR} mc=${MC_DIR} nuclear=${ATOME_NUCLEAR_DIR} ndgen=${ATOME_NDGEN_DIR} astro=${ATOME_ASTRO_DIR} results=${ATOME_RESULTS_DIR}"
  if [[ "${ONLY}" == "all" || "${ONLY}" == "core" ]]; then
    echo "[1/5 core]    RUSTFLAGS='-C target-cpu=native' cargo bench -p atome-kernel --bench kernel_bench"
  fi
  if [[ "${ONLY}" == "all" || "${ONLY}" == "mc" ]]; then
    echo "[2/5 mc]      RUSTFLAGS='-C target-cpu=native' cargo bench -p atome-mc-cuda --bench mc_cuda_bench"
  fi
  if [[ "${ONLY}" == "all" || "${ONLY}" == "nuclear" ]]; then
    echo "[3/5 nuclear] atome-sfr-bench profile kernel all (--fast & --fine), profile all --fast --detail, atg-bench --backend cpu --fast, atome-continuous-mc bench-scaling + threads(1,2,4,8)"
  fi
  if [[ "${ONLY}" == "all" || "${ONLY}" == "ndgen" ]]; then
    echo "[4/5 ndgen]   OxCaml main.exe CLI timed x7 + peak RSS, plus bench_ndgen.exe (29 in-process kernels + 1/2/4/8 domain scaling)"
  fi
  if [[ "${ONLY}" == "all" || "${ONLY}" == "astro" ]]; then
    echo "[5/5 astro]   atome-astro --mode bench, atome-galaxy --mode bench, atome-stars --mode bench"
  fi
  if [[ ("${ONLY}" == "all" && "${SKIP_PMU}" -eq 0) || "${ONLY}" == "pmu" ]]; then
    echo "[5.5 pmu]     python3 scripts/run_cpu_pmu_profile.py --out-dir ${OUT_DIR}/pmu (xctrace on macOS / perf on Linux)"
  fi
  echo "[aggregate]   cpu_microbench_master.csv + CPU_MICROBENCH_REPORT.md + SHA256SUMS"
  exit 0
fi

mkdir -p "${OUT_DIR}/core" "${OUT_DIR}/mc" "${OUT_DIR}/nuclear" "${OUT_DIR}/ndgen" "${OUT_DIR}/astro" "${OUT_DIR}/pmu" "${OUT_DIR}/logs"

export RUSTFLAGS="${RUSTFLAGS:--C target-cpu=native}"

# - Stage 0: Host & Toolchain Metadata - #
atome_log_info "Capturing host hardware and repository revisions into ${OUT_DIR}/env.txt"
{
  echo "timestamp_utc=${STAMP}"
  echo "os=$(uname -s)"
  echo "os_release=$(uname -r)"
  echo "arch=$(uname -m)"
  if [[ "$(uname -s)" == "Darwin" ]]; then
    echo "cpu_brand=$(sysctl -n machdep.cpu.brand_string 2>/dev/null || echo unknown)"
    echo "cpu_physical=$(sysctl -n hw.physicalcpu 2>/dev/null || echo unknown)"
    echo "cpu_logical=$(sysctl -n hw.logicalcpu 2>/dev/null || echo unknown)"
    echo "ram_bytes=$(sysctl -n hw.memsize 2>/dev/null || echo unknown)"
    echo "l1d_cache_bytes=$(sysctl -n hw.l1dcachesize 2>/dev/null || echo unknown)"
    echo "l2_cache_bytes=$(sysctl -n hw.l2cachesize 2>/dev/null || echo unknown)"
  elif command -v lscpu >/dev/null 2>&1; then
    echo "cpu_brand=$(lscpu | awk -F: '/Model name/ {gsub(/^ +/, "", $2); print $2; exit}')"
    echo "cpu_logical=$(nproc 2>/dev/null || echo unknown)"
  fi
  echo "rustc=$(rustc --version 2>/dev/null || echo unknown)"
  echo "rustflags=${RUSTFLAGS}"
  for entry in \
    "atome-core:${ATOME_CORE_DIR}" \
    "atome-mc:${MC_DIR}" \
    "atome-nuclear:${ATOME_NUCLEAR_DIR}" \
    "atome-ndgen:${ATOME_NDGEN_DIR}" \
    "atome-astro:${ATOME_ASTRO_DIR}" \
    "atome-results:${ATOME_RESULTS_DIR}"; do
    rname="${entry%%:*}"
    rpath="${entry#*:}"
    if [[ -d "${rpath}/.git" ]]; then
      rbr="$(git -C "${rpath}" rev-parse --abbrev-ref HEAD 2>/dev/null || echo unknown)"
      rsha="$(git -C "${rpath}" rev-parse --short HEAD 2>/dev/null || echo unknown)"
      echo "repo_${rname//-/_}=${rbr}@${rsha}"
    fi
  done
} > "${OUT_DIR}/env.txt"

# - Stage 1: atome-core (Criterion kernel_bench) - #
if [[ "${ONLY}" == "all" || "${ONLY}" == "core" ]]; then
  atome_log_info "[1/5] Running atome-core Criterion microbenchmarks (atome-kernel)"
  (
    cd "${ATOME_CORE_DIR}"
    cargo bench -p atome-kernel --bench kernel_bench
  ) 2>&1 | tee "${OUT_DIR}/core/kernel_bench.log"
  if [[ -d "${ATOME_CORE_DIR}/target/criterion" ]]; then
    python3 - "${ATOME_CORE_DIR}/target/criterion" "${OUT_DIR}/core/core_criterion.csv" <<'PY'
import csv, json, sys
from pathlib import Path

crit_dir = Path(sys.argv[1])
out_csv = Path(sys.argv[2])
rows = []
for est_path in sorted(crit_dir.glob("*/new/estimates.json")):
    bench_name = est_path.parent.parent.name
    data = json.loads(est_path.read_text())
    med_ns = float(data["median"]["point_estimate"])
    lo_ns = float(data["median"]["confidence_interval"]["lower_bound"])
    hi_ns = float(data["median"]["confidence_interval"]["upper_bound"])
    mean_ns = float(data["mean"]["point_estimate"])
    std_ns = float(data["std_dev"]["point_estimate"])
    rows.append([bench_name, f"{med_ns:.2f}", f"{lo_ns:.2f}", f"{hi_ns:.2f}", f"{mean_ns:.2f}", f"{std_ns:.2f}"])

with out_csv.open("w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["benchmark", "median_ns", "ci_lo_ns", "ci_hi_ns", "mean_ns", "std_dev_ns"])
    w.writerows(rows)
print(f"Wrote {len(rows)} Criterion rows -> {out_csv}")
PY
  fi
fi

# - Stage 2: atome-mc (mc_cuda_bench host emulation) - #
if [[ "${ONLY}" == "all" || "${ONLY}" == "mc" ]]; then
  atome_log_info "[2/5] Running atome-mc-cuda host-emulation microbenchmarks (mc_cuda_bench)"
  (
    cd "${MC_DIR}"
    cargo bench -p atome-mc-cuda --bench mc_cuda_bench
  ) 2>&1 | tee "${OUT_DIR}/mc/mc_cuda_bench.log"
fi

# - Stage 3: atome-nuclear & atome-sfr-bench - #
if [[ "${ONLY}" == "all" || "${ONLY}" == "nuclear" ]]; then
  atome_log_info "[3/5] Building release atome-sfr-bench & atome-continuous-mc"
  if [[ "${SKIP_BUILD}" -eq 0 ]]; then
    (cd "${ATOME_RESULTS_DIR}" && cargo build --release -p atome-sfr-bench)
    (cd "${ATOME_NUCLEAR_DIR}" && cargo build --release -p atome-continuous-mc --locked)
  fi
  SFR_BIN="${ATOME_RESULTS_DIR}/target/release/atome-sfr-bench"
  MC_BIN="${ATOME_NUCLEAR_DIR}/target/release/atome-continuous-mc"
  if [[ ! -x "${SFR_BIN}" ]]; then
    echo "error: missing ${SFR_BIN}" >&2
    exit 1
  fi
  if [[ ! -x "${MC_BIN}" ]]; then
    echo "error: missing ${MC_BIN}" >&2
    exit 1
  fi

  atome_log_info "[3a/5] Isolated nuclear micro-kernels (Fast & Fine)"
  "${SFR_BIN}" profile kernel all --fast --min-ms 1000 \
    2>&1 | tee "${OUT_DIR}/nuclear/profile_kernel_fast.log"
  "${SFR_BIN}" profile kernel all --fine --min-ms 1500 \
    2>&1 | tee "${OUT_DIR}/nuclear/profile_kernel_fine.log"

  atome_log_info "[3b/5] Multiphysics solver stage profile (Fast --detail)"
  "${SFR_BIN}" profile all --fast --detail --csv "${OUT_DIR}/nuclear/solver_profile_fast.csv" \
    2>&1 | tee "${OUT_DIR}/nuclear/solver_profile_fast.log"

  atome_log_info "[3c/5] Continuous-energy MC CPU weak scaling (icbep-godiva, stable vs energy)"
  rm -f "${OUT_DIR}/nuclear/mc_cpu_scaling.csv"
  "${MC_BIN}" bench-scaling --deck icbep-godiva --backend cpu \
    --counts 10000,50000,200000 --batches 8 --inactive 2 --seed 42 --order both \
    --out-csv "${OUT_DIR}/nuclear/mc_cpu_scaling.csv" \
    2>&1 | tee "${OUT_DIR}/nuclear/mc_cpu_scaling.log"

  atome_log_info "[3d/5] Continuous-energy MC CPU thread scaling (icbep-godiva, 1,2,4,8 threads)"
  THREAD_CSV="${OUT_DIR}/nuclear/mc_cpu_threads.csv"
  echo "threads,histories,wall_s,rate_p_s,speedup_vs_1t,efficiency_pct" > "${THREAD_CSV}"
  BASE_RATE=""
  for t in 1 2 4 8; do
    TLOG="${OUT_DIR}/nuclear/mc_cpu_t${t}.log"
    "${MC_BIN}" run --deck icbep-godiva --backend cpu \
      --histories 100000 --batches 8 --inactive 2 --seed 42 \
      --threads "${t}" --order stable --physics ce \
      2>&1 | tee "${TLOG}"
    STATS="$(python3 - "${TLOG}" "${BASE_RATE:-0}" <<'PY'
import re, sys
from pathlib import Path

txt = Path(sys.argv[1]).read_text()
base = float(sys.argv[2])
m_wall = re.search(r"wall_s=([0-9.eE+-]+)", txt)
m_rate = re.search(r"rate_p_s=([0-9.eE+-]+)", txt)
wall = float(m_wall.group(1)) if m_wall else 0.0
rate = float(m_rate.group(1)) if m_rate else 0.0
if base <= 0.0:
    base = rate
spd = (rate / base) if base > 0.0 else 0.0
print(f"{wall:.4f},{rate:.1f},{spd:.3f},{base:.6f}")
PY
)"
    WALL_S="$(echo "${STATS}" | cut -d',' -f1)"
    RATE_PS="$(echo "${STATS}" | cut -d',' -f2)"
    SPD="$(echo "${STATS}" | cut -d',' -f3)"
    if [[ -z "${BASE_RATE}" ]]; then
      BASE_RATE="$(echo "${STATS}" | cut -d',' -f4)"
    fi
    EFF="$(python3 - "${SPD}" "${t}" <<'PY'
import sys
s, t = float(sys.argv[1]), float(sys.argv[2])
print(f"{(s / t) * 100.0:.1f}" if t > 0 else "0.0")
PY
)"
    echo "${t},100000,${WALL_S},${RATE_PS},${SPD},${EFF}" >> "${THREAD_CSV}"
  done

  atome_log_info "[3e/5] ATG 5-insight CPU microbenchmark"
  "${SFR_BIN}" atg-bench "${OUT_DIR}/nuclear/atg_cpu" --backend cpu --fast \
    2>&1 | tee "${OUT_DIR}/nuclear/atg_cpu_bench.log"
fi

# - Stage 4: atome-ndgen (OxCaml native) - #
if [[ "${ONLY}" == "all" || "${ONLY}" == "ndgen" ]]; then
  atome_log_info "[4/5] Running atome-ndgen (OxCaml) native CPU microbenchmarks"
  NDGEN_BIN="${ATOME_NDGEN_DIR}/_build/default/bin/main.exe"
  if [[ ! -x "${NDGEN_BIN}" ]]; then
    echo "error: OxCaml binary not found at ${NDGEN_BIN}; build with dune build --profile release bin/main.exe" >&2
    exit 1
  fi
  python3 - "${NDGEN_BIN}" "${ATOME_NDGEN_DIR}" "${OUT_DIR}/ndgen/ndgen_cpu_bench.csv" <<'PY'
import csv, os, platform, re, shutil, statistics, subprocess, sys, tempfile, time
from pathlib import Path

exe = sys.argv[1]
repo = Path(sys.argv[2])
out_csv = Path(sys.argv[3])
is_mac = platform.system() == "Darwin"

def run_once(args):
    t0 = time.perf_counter()
    r = subprocess.run([exe, *args], capture_output=True, text=True)
    dt_ms = (time.perf_counter() - t0) * 1000.0
    if r.returncode != 0:
        raise RuntimeError(f"atome-ndgen {args} failed (rc={r.returncode}): {r.stderr[:400]}")
    return dt_ms

def measure_rss_mib(args):
    if is_mac and os.path.exists("/usr/bin/time"):
        r = subprocess.run(["/usr/bin/time", "-l", exe, *args], capture_output=True, text=True)
        m = re.search(r"(\d+)\s+maximum resident set size", r.stderr)
        return (int(m.group(1)) / (1024.0 * 1024.0)) if m else 0.0
    if os.path.exists("/usr/bin/time"):
        r = subprocess.run(["/usr/bin/time", "-v", exe, *args], capture_output=True, text=True)
        m = re.search(r"Maximum resident set size \(kbytes\):\s*(\d+)", r.stderr)
        return (int(m.group(1)) / 1024.0) if m else 0.0
    return 0.0

rows = []
with tempfile.TemporaryDirectory(prefix="atome_ndgen_bench_") as td:
    td_path = Path(td)
    ecco_dir = td_path / "ecco33"
    spx_dir = td_path / "spx_v15"

    def bench_case(name, fn_args, scale):
        # Warmup
        args = fn_args(True)
        run_once(args)
        samples = []
        for i in range(7):
            args = fn_args(i == 0)
            samples.append(run_once(args))
        samples.sort()
        rss_mib = measure_rss_mib(fn_args(True))
        med = statistics.median(samples)
        p95 = samples[int((len(samples) - 1) * 0.95)]
        rows.append([name, scale, len(samples), f"{samples[0]:.2f}", f"{med:.2f}", f"{p95:.2f}", f"{samples[-1]:.2f}", f"{rss_mib:.2f}"])
        print(f"  ndgen {name:<26} med={med:7.2f} ms  min={samples[0]:7.2f}  p95={p95:7.2f}  rss={rss_mib:.1f} MiB")

    def clean_dir(d):
        if d.exists():
            shutil.rmtree(d)
        return str(d)

    bench_case("reconr-check", lambda _r: ["reconr-check"], "endf_builtin")
    bench_case("emit-synthetic-ecco33", lambda _r: ["emit-synthetic-ecco33", clean_dir(ecco_dir)], "33G_synth")
    bench_case("emit-synthetic-spx-v15", lambda _r: ["emit-synthetic-spx-v15", clean_dir(spx_dir)], "spx_v15_33G")
    bench_case("inspect-errorr", lambda _r: ["inspect-errorr", str(repo / "test/fixtures/errorr_mini_4g.tape")], "4G_errorr")
    # Ensure ecco33 bundle exists for atg-analyze-bundle
    clean_dir(ecco_dir)
    run_once(["emit-synthetic-ecco33", str(ecco_dir)])
    bench_case("atg-analyze-bundle", lambda _r: ["atg-analyze-bundle", str(ecco_dir)], "33G_bundle")

with out_csv.open("w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["workload", "scale", "iters", "min_ms", "median_ms", "p95_ms", "max_ms", "peak_rss_mib"])
    w.writerows(rows)
PY
  NDGEN_BENCH_EXE="${ATOME_NDGEN_DIR}/_build/default/bench/bench_ndgen.exe"
  if [[ -x "${NDGEN_BENCH_EXE}" ]]; then
    atome_log_info "[4b/5] Running atome-ndgen in-process OxCaml kernel microbenchmark"
    "${NDGEN_BENCH_EXE}" \
      --fixtures "${ATOME_NDGEN_DIR}/test/fixtures" \
      --out-csv "${OUT_DIR}/ndgen/ndgen_kernels_microbench.csv" \
      --domains-csv "${OUT_DIR}/ndgen/ndgen_domain_scaling.csv" \
      --min-ms 300 --samples 7 \
      2>&1 | tee "${OUT_DIR}/ndgen/ndgen_kernels.log"
  fi
fi

# - Stage 5: atome-astro (BH, Galaxy, Stars) - #
if [[ "${ONLY}" == "all" || "${ONLY}" == "astro" ]]; then
  atome_log_info "[5/5] Building & running atome-astro CPU benchmark suites"
  if [[ "${SKIP_BUILD}" -eq 0 ]]; then
    (cd "${ATOME_ASTRO_DIR}" && cargo build --release -p atome-astro-rt -p atome-astro-galaxy -p atome-astro-stars)
  fi
  ASTRO_BIN="${ATOME_ASTRO_DIR}/target/release/atome-astro"
  GAL_BIN="${ATOME_ASTRO_DIR}/target/release/atome-galaxy"
  STARS_BIN="${ATOME_ASTRO_DIR}/target/release/atome-stars"

  atome_log_info "[5a/5] Black Hole CPU benchmark suite"
  "${ASTRO_BIN}" --mode bench --out-dir "${OUT_DIR}/astro" \
    2>&1 | tee "${OUT_DIR}/astro/bh_cpu_bench.log"

  atome_log_info "[5b/5] Galaxy CPU benchmark suite"
  "${GAL_BIN}" --mode bench --out-dir "${OUT_DIR}/astro" \
    2>&1 | tee "${OUT_DIR}/astro/galaxy_cpu_bench.log"

  atome_log_info "[5c/5] Track E Stars CPU benchmark suite"
  "${STARS_BIN}" --mode bench --out-dir "${OUT_DIR}/astro" \
    2>&1 | tee "${OUT_DIR}/astro/stars_cpu_bench.log"
fi

# - Stage 5.5: Cross-Platform CPU Hardware PMU Profiling (xctrace / perf) - #
if [[ ("${ONLY}" == "all" && "${SKIP_PMU}" -eq 0) || "${ONLY}" == "pmu" ]]; then
  atome_log_info "[5.5 pmu] Running hardware PMU profiling (cache misses, dTLB, branch mispredictions, TMA)"
  PMU_ARGS=(
    --out-dir "${OUT_DIR}/pmu"
    --core-dir "${ATOME_CORE_DIR}"
    --mc-dir "${MC_DIR}"
    --nuclear-dir "${ATOME_NUCLEAR_DIR}"
    --ndgen-dir "${ATOME_NDGEN_DIR}"
    --astro-dir "${ATOME_ASTRO_DIR}"
    --results-dir "${ATOME_RESULTS_DIR}"
  )
  if [[ "${SKIP_BUILD}" -eq 1 ]]; then
    PMU_ARGS+=(--skip-build)
  fi
  python3 "${SCRIPT_DIR}/run_cpu_pmu_profile.py" "${PMU_ARGS[@]}" \
    2>&1 | tee "${OUT_DIR}/pmu/pmu_profile.log"
fi

# - Stage 6: Master CSV + Markdown Report + SHA256SUMS - #
atome_log_info "Aggregating master CSV and report in ${OUT_DIR}"
python3 - "${OUT_DIR}" <<'PY'
import csv, re, sys
from pathlib import Path

out = Path(sys.argv[1])
env = {}
env_path = out / "env.txt"
if env_path.exists():
    for line in env_path.read_text().splitlines():
        if "=" in line:
            k, v = line.split("=", 1)
            env[k] = v

master_rows = []
md = [
    "# Atome Ecosystem — Full Detailed CPU Microbenchmark Report",
    "",
    f"- **Timestamp (UTC):** `{env.get('timestamp_utc', 'unknown')}`",
    f"- **CPU:** `{env.get('cpu_brand', env.get('arch', 'unknown'))}` "
    f"(`{env.get('cpu_physical', '?')}` phys / `{env.get('cpu_logical', '?')}` log cores, "
    f"L1D `{env.get('l1d_cache_bytes', '?')}` B, L2 `{env.get('l2_cache_bytes', '?')}` B, "
    f"RAM `{int(env.get('ram_bytes', '0')) / (1024**3):.1f} GiB`)"
    if env.get("ram_bytes", "0").isdigit()
    else f"- **CPU:** `{env.get('cpu_brand', env.get('arch', 'unknown'))}`",
    f"- **Toolchain:** `{env.get('rustc', 'unknown')}` | `RUSTFLAGS={env.get('rustflags', '')}`",
    "",
    "## 1. Layer 1 — `atome-core` (Criterion `kernel_bench`)",
    "",
]

core_csv = out / "core" / "core_criterion.csv"
if core_csv.exists():
    md += ["| Benchmark | Median (ns) | 95% CI Low (ns) | 95% CI High (ns) | Mean (ns) | Std Dev (ns) |",
           "| :--- | ---: | ---: | ---: | ---: | ---: |"]
    for r in csv.DictReader(core_csv.open()):
        med_ms = float(r["median_ns"]) * 1e-6
        thr = (1e9 / float(r["median_ns"])) if float(r["median_ns"]) > 0 else 0.0
        master_rows.append(["core", "criterion", r["benchmark"], "default", f"{med_ms:.6f}", f"{thr:.1f}", "ops/s", ""])
        md.append(f"| `{r['benchmark']}` | {r['median_ns']} | {r['ci_lo_ns']} | {r['ci_hi_ns']} | {r['mean_ns']} | {r['std_dev_ns']} |")
else:
    md.append("_(not run)_")
md.append("")

md += ["## 2. Layer 2 — `atome-mc` (`mc_cuda_bench` host emulation)", ""]
mc_log = out / "mc" / "mc_cuda_bench.log"
if mc_log.exists():
    txt = mc_log.read_text()
    md += ["| Kernel | Scale | Median (ms) | Throughput | Memory | Digest |",
           "| :--- | :---: | ---: | ---: | :---: | :--- |"]
    for m in re.finditer(
        r"n=(\d+)\s+\|\s+host=(\d+ B/p).*?\|\s+push=([0-9.]+) ms \(([0-9.]+) M/s\)\s+\|\s+compact_into=([0-9.]+) ms \(([0-9.]+) M/s\).*?digest=(0x[0-9a-f]+)",
        txt,
    ):
        n, mem, p_ms, p_rate, c_ms, c_rate, dig = m.groups()
        master_rows.append(["mc", "mc_cuda_bench", "bank_push", f"n={n}", p_ms, p_rate, "M/s", mem])
        master_rows.append(["mc", "mc_cuda_bench", "bank_compact_into", f"n={n}", c_ms, c_rate, "M/s", mem])
        md.append(f"| `bank_push` | `n={n}` | {p_ms} | {p_rate} M/s | {mem} | `{dig}` |")
        md.append(f"| `bank_compact_into` | `n={n}` | {c_ms} | {c_rate} M/s | {mem} | `{dig}` |")
    for m in re.finditer(
        r"(canonical_reduce_f64|reduce_tallies)\s+\(([^)]+)\)\s+\|\s+med=([0-9.]+) ms \(([0-9.]+) M/s,\s*([0-9.]+) GB/s\)",
        txt,
    ):
        k, sc, ms, mps, gbps = m.groups()
        master_rows.append(["mc", "mc_cuda_bench", k, sc, ms, gbps, "GB/s", f"{mps} M/s"])
        md.append(f"| `{k}` | `{sc}` | {ms} | {mps} M/s ({gbps} GB/s) | — | — |")
else:
    md.append("_(not run)_")
md.append("")

md += ["## 3. Layer 3 — `atome-nuclear` & `atome-sfr-bench`", ""]
for label, log_name in [("3a. Micro-Kernels (Fast)", "profile_kernel_fast.log"),
                        ("3b. Micro-Kernels (Fine)", "profile_kernel_fine.log")]:
    lp = out / "nuclear" / log_name
    if not lp.exists():
        continue
    md += [f"### {label}", "", "| Kernel | Calls | Total (ms) | µs/call | Detail |", "| :--- | ---: | ---: | ---: | :--- |"]
    for line in lp.read_text().splitlines():
        m = re.match(r"^\s*(spmv|ic0|pcg|tdma|bondarenko|cram)\s+(\d+)\s+([0-9.]+)\s+([0-9.]+)\s+(.*)$", line)
        if m:
            k, calls, tot, us, det = m.groups()
            sc = "fast" if "fast" in log_name else "fine"
            master_rows.append(["nuclear", f"profile_kernel_{sc}", k, sc, f"{float(us)*1e-3:.6f}", f"{1e6/float(us) if float(us)>0 else 0:.1f}", "calls/s", det.strip()])
            md.append(f"| `{k}` | {calls} | {tot} | {us} | {det.strip()} |")
    md.append("")

sp_csv = out / "nuclear" / "solver_profile_fast.csv"
if sp_csv.exists():
    md += ["### 3c. Multiphysics Solver Profile (Fast `--detail`)", "", "```csv"]
    lines = sp_csv.read_text().splitlines()
    md += lines[:35] + (["..."] if len(lines) > 35 else []) + ["```", ""]

sc_csv = out / "nuclear" / "mc_cpu_scaling.csv"
if sc_csv.exists():
    md += ["### 3d. Continuous-Energy MC CPU Weak Scaling (`icbep-godiva`, toy XS)", "",
           "| Order | Histories/batch | Active h | k_mean | Rate (p/s) | Wall (s) | Rounds | Est. VRAM (MiB) |",
           "| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"]
    for r in csv.DictReader(sc_csv.open()):
        order = r.get("order", "")
        n = r.get("histories_per_batch", r.get("histories", r.get("n", "")))
        act = r.get("active_histories", "")
        k_m = r.get("k_mean", "")
        rate = r.get("active_p_per_s", r.get("rate_p_s", r.get("rate", "0")))
        wall = r.get("wall_s", r.get("wall", "0"))
        rounds = r.get("total_rounds", r.get("rounds", ""))
        vram = r.get("vram_est_mib", r.get("est_vram_mib", ""))
        master_rows.append(["nuclear", "continuous_mc_cpu", f"icbep-godiva_{order}", f"n={n}", f"{float(wall)*1e3:.2f}" if wall else "0", rate, "p/s", f"active={act} rounds={rounds}"])
        md.append(f"| `{order}` | {n} | {act} | {k_m} | {rate} | {wall} | {rounds} | {vram} |")
    md.append("")

th_csv = out / "nuclear" / "mc_cpu_threads.csv"
if th_csv.exists():
    md += ["### 3e. Continuous-Energy MC CPU Thread Scaling (`icbep-godiva`, 100k histories/batch)", "",
           "| Threads | Wall (s) | Rate (p/s) | Speedup vs 1T | Efficiency (%) |",
           "| ---: | ---: | ---: | ---: | ---: |"]
    for r in csv.DictReader(th_csv.open()):
        master_rows.append(["nuclear", "continuous_mc_threads", f"t={r['threads']}", "n=100000", f"{float(r['wall_s'])*1e3:.2f}", r["rate_p_s"], "p/s", f"spd={r['speedup_vs_1t']}x eff={r['efficiency_pct']}%"])
        md.append(f"| {r['threads']} | {r['wall_s']} | {r['rate_p_s']} | {r['speedup_vs_1t']}x | {r['efficiency_pct']}% |")
    md.append("")

atg_sum = out / "nuclear" / "atg_cpu" / "atg_vs_wave4_summary.csv"
if atg_sum.exists():
    md += ["### 3f. ATG 5-Insight CPU Summary (`atg_vs_wave4_summary.csv`)", "",
           "| Insight | Metric | Wave 4 Baseline | ATG Result | Verdict |",
           "| :--- | :--- | :--- | :--- | :---: |"]
    for r in csv.DictReader(atg_sum.open()):
        md.append(f"| `{r.get('insight','')}` | {r.get('metric','')} | {r.get('wave4_baseline','')} | {r.get('atg_result','')} | **{r.get('verdict','')}** |")
    md.append("")

md += ["## 4. Layer 4 — `atome-ndgen` (OxCaml 5.4.0+ox Native)", ""]
nd_csv = out / "ndgen" / "ndgen_cpu_bench.csv"
if nd_csv.exists():
    md += ["### 4a. CLI End-to-End Latency & Peak RSS", "",
           "| Workload | Scale | Iters | Min (ms) | Median (ms) | P95 (ms) | Max (ms) | Peak RSS (MiB) |",
           "| :--- | :---: | ---: | ---: | ---: | ---: | ---: | ---: |"]
    for r in csv.DictReader(nd_csv.open()):
        master_rows.append(["ndgen", "oxcaml_cli", r["workload"], r["scale"], r["median_ms"], f"{1000.0/float(r['median_ms']) if float(r['median_ms'])>0 else 0:.2f}", "runs/s", f"rss={r['peak_rss_mib']}MiB"])
        md.append(f"| `{r['workload']}` | `{r['scale']}` | {r['iters']} | {r['min_ms']} | {r['median_ms']} | {r['p95_ms']} | {r['max_ms']} | {r['peak_rss_mib']} |")
    md.append("")
else:
    md.append("_(not run)_")
    md.append("")

nd_k_csv = out / "ndgen" / "ndgen_kernels_microbench.csv"
if nd_k_csv.exists():
    md += ["### 4b. In-Process OxCaml Kernel Microbenchmarks (Real ENDF/B-VIII.0 `Pu-241`)", "",
           "| Kernel | Scale | Median (µs) | Min (µs) | P95 (µs) | Throughput | GC Alloc (minor/major w) | Detail |",
           "| :--- | :---: | ---: | ---: | ---: | ---: | :---: | :--- |"]
    for r in csv.DictReader(nd_k_csv.open()):
        med_ms = float(r["median_us"]) * 1e-3
        master_rows.append(["ndgen", "oxcaml_kernel", r["kernel"], r["scale"], f"{med_ms:.6f}", r["throughput"], r["unit"], f"alloc={r['minor_words_per_call']}/{r['major_words_per_call']}w"])
        md.append(f"| `{r['kernel']}` | `{r['scale']}` | {float(r['median_us']):.2f} | {float(r['min_us']):.2f} | {float(r['p95_us']):.2f} | {r['throughput']} {r['unit']} | {r['minor_words_per_call']} / {r['major_words_per_call']} | {r['detail']} |")
    md.append("")

nd_d_csv = out / "ndgen" / "ndgen_domain_scaling.csv"
if nd_d_csv.exists():
    md += ["### 4c. OxCaml Multi-Domain Scaling (`RECONR` & `BROADR` on Real `Pu-241`)", "",
           "| Kernel | Domains | Knots | Median (ms) | kknots/s | Speedup vs 1D | Efficiency (%) |",
           "| :--- | ---: | ---: | ---: | ---: | ---: | ---: |"]
    for r in csv.DictReader(nd_d_csv.open()):
        md.append(f"| `{r['kernel']}` | {r['domains']} | {r['knots']} | {r['median_ms']} | {r['kknots_per_s']} | {r['speedup_vs_1d']}x | {r['efficiency_pct']}% |")
    md.append("")

md += ["## 5. Layer 5 — `atome-astro` (Black Holes, Galaxies & Stars)", ""]
bh_csv = out / "astro" / "bench_blackhole.csv"
if bh_csv.exists():
    md += ["### 5a. Black Hole Suite (`bench_blackhole.csv`)", "",
           "| Benchmark | Backend | Dims | SPP | Steps | Wall (ms) | Throughput |",
           "| :--- | :---: | :---: | ---: | ---: | ---: | ---: |"]
    for r in csv.DictReader(bh_csv.open()):
        dims = f"{r['width']}x{r['height']}"
        master_rows.append(["astro", "bh_cpu", r["name"], dims, r["wall_ms"], r["throughput"], r["unit"], f"spp={r['spp']} steps={r['max_steps']}"])
        md.append(f"| `{r['name']}` | {r['backend']} | {dims} | {r['spp']} | {r['max_steps']} | {float(r['wall_ms']):.2f} | {float(r['throughput']):.4f} {r['unit']} |")
    md.append("")

gal_csv = out / "astro" / "bench_galaxy.csv"
if gal_csv.exists():
    md += ["### 5b. Galaxy Suite (`bench_galaxy.csv`)", "",
           "| Benchmark | Backend | N | Steps | ms/step | Throughput |",
           "| :--- | :---: | ---: | ---: | ---: | ---: |"]
    for r in csv.DictReader(gal_csv.open()):
        master_rows.append(["astro", "galaxy_cpu", r["name"], f"n={r['particles']}", r["ms_per_step"], r["throughput"], r["unit"], f"steps={r['steps']}"])
        md.append(f"| `{r['name']}` | {r['backend']} | {r['particles']} | {r['steps']} | {float(r['ms_per_step']):.2f} | {float(r['throughput']):.3f} {r['unit']} |")
    md.append("")

stars_log = out / "astro" / "stars_cpu_bench.log"
if stars_log.exists():
    md += ["### 5c. Track E Stars CPU Suite (`stars_cpu_bench.log`)", "",
           "| Workload | Backend | Dims | Wall (ms) | Throughput (mrays/s) |",
           "| :--- | :---: | :---: | ---: | ---: |"]
    for line in stars_log.read_text().splitlines():
        m = re.search(r"name=([^\s,]+).*?dims=([^\s,]+).*?wall_ms=([0-9.]+).*?thr=([0-9.]+)", line)
        if m:
            name, dims, wms, thr = m.groups()
            master_rows.append(["astro", "stars_cpu", name, dims, wms, thr, "mrays/s", ""])
            md.append(f"| `{name}` | cpu | {dims} | {wms} | {thr} |")
    md.append("")

pmu_csv = out / "pmu" / "cpu_pmu_counters.csv"
if pmu_csv.exists():
    md += ["## 6. Hardware PMU Counters (IPC, Cache Misses & Branch Mispredictions)", "",
           "| Layer | Workload | Backend | IPC | L1D Load MPKI | L1D Total MPKI | dTLB MPKI | LLC Miss % | Branch MPKI | Branch Miss % | Cond / Other Br Miss | Mem Spec Flush | TMA (Use / Proc / Del / Disc %) |",
           "| :--- | :--- | :---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | :---: | ---: | :---: |"]
    for r in csv.DictReader(pmu_csv.open()):
        def _fv(col, suffix=""):
            val = (r.get(col) or "").strip()
            return f"{val}{suffix}" if val else "—"
        bc = (r.get("branch_cond_misses") or "").strip()
        bo = (r.get("branch_other_misses") or "").strip()
        br_split = f"{int(bc):,} / {int(bo):,}" if bc and bo else "—"
        ms = (r.get("mem_spec_flushes") or "").strip()
        ms_s = f"{int(ms):,}" if ms else "—"
        tu = (r.get("tma_useful_pct") or "").strip()
        tma = f"{tu} / {r.get('tma_processing_pct','')} / {r.get('tma_delivery_pct','')} / {r.get('tma_discarded_pct','')}" if tu else "—"
        md.append(
            f"| `{r.get('layer','')}` | `{r.get('workload','')}` | `{r.get('backend','')}` | "
            f"**{_fv('ipc')}** | {_fv('l1d_load_mpki')} | {_fv('l1d_total_mpki')} | "
            f"{_fv('dtlb_mpki')} | {_fv('llc_miss_pct','%')} | {_fv('branch_mpki')} | "
            f"{_fv('branch_miss_pct','%')} | {br_split} | {ms_s} | {tma} |"
        )
    md.append("")

with (out / "cpu_microbench_master.csv").open("w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["layer", "suite", "kernel", "scale", "median_ms", "throughput", "unit", "detail"])
    w.writerows(master_rows)

report = out / "CPU_MICROBENCH_REPORT.md"
report.write_text("\n".join(md) + "\n")
print(f"Wrote {len(master_rows)} master rows -> {out / 'cpu_microbench_master.csv'}")
print(f"Wrote report -> {report}")
PY

(
  cd "${OUT_DIR}"
  find . -type f ! -name 'SHA256SUMS' | sort | while IFS= read -r rel; do
    printf '%s  %s\n' "$(atome_sha256_file "${rel}")" "${rel}"
  done > SHA256SUMS
)

atome_log_info "CPU microbenchmark suite COMPLETE -> ${OUT_DIR}/CPU_MICROBENCH_REPORT.md"
