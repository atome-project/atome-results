#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Check CPU PMU counters CSV against locked Pass 3 regression thresholds."""

from __future__ import annotations

import argparse
import csv
import sys
from pathlib import Path

# Locked Apple M2 Pass 3 thresholds (~15-20% noise margin above Pass 3 peaks).
THRESHOLDS: dict[str, dict[str, tuple[str, float]]] = {
    "core/csr_transpose": {
        "ipc": (">=", 4.20),
        "dtlb_mpki": ("<=", 0.10),
        "l1d_total_mpki": ("<=", 4.0),
        "memspec_mpmi": ("<=", 60.0),
        "tma_discarded_pct": ("<=", 12.0),
    },
    "core/pav_increasing_f64": {
        "ipc": (">=", 3.50),
        "dtlb_mpki": ("<=", 0.10),
        "l1d_total_mpki": ("<=", 1.2),
        "memspec_mpmi": ("<=", 75.0),
        "tma_discarded_pct": ("<=", 20.0),
    },
    "core/tdma_solve": {
        "ipc": (">=", 2.25),
        "dtlb_mpki": ("<=", 0.10),
        "l1d_total_mpki": ("<=", 0.4),
        "memspec_mpmi": ("<=", 75.0),
        "tma_discarded_pct": ("<=", 10.0),
    },
    "core/tdma_solve_batch4": {
        "ipc": (">=", 4.50),
        "dtlb_mpki": ("<=", 0.10),
        "l1d_total_mpki": ("<=", 0.3),
        "memspec_mpmi": ("<=", 45.0),
        "tma_discarded_pct": ("<=", 10.0),
    },
    "mc/mc_cuda_bench_host": {
        "ipc": (">=", 3.80),
        "dtlb_mpki": ("<=", 1.00),
        "l1d_load_mpki": ("<=", 8.0),
        "memspec_mpmi": ("<=", 5.0),
        "tma_discarded_pct": ("<=", 4.0),
    },
    "nuclear/spmv_fine": {
        "ipc": (">=", 2.15),
        "dtlb_mpki": ("<=", 1.00),
        "memspec_mpmi": ("<=", 15.0),
        "tma_discarded_pct": ("<=", 18.0),
    },
    "nuclear/ic0_fine": {
        "ipc": (">=", 2.45),
        "dtlb_mpki": ("<=", 0.60),
        "memspec_mpmi": ("<=", 15.0),
        "tma_discarded_pct": ("<=", 18.0),
    },
    "nuclear/pcg_fine": {
        "ipc": (">=", 2.35),
        "dtlb_mpki": ("<=", 1.00),
        "memspec_mpmi": ("<=", 70.0),
        "tma_discarded_pct": ("<=", 20.0),
    },
    "nuclear/tdma_fine": {
        "ipc": (">=", 3.90),
        "dtlb_mpki": ("<=", 0.10),
        "l1d_total_mpki": ("<=", 0.2),
        "memspec_mpmi": ("<=", 15.0),
        "tma_discarded_pct": ("<=", 3.0),
    },
    "nuclear/continuous_mc_godiva_1t": {
        "ipc": (">=", 3.00),
        "dtlb_mpki": ("<=", 1.20),
        "l1d_total_mpki": ("<=", 4.0),
        "memspec_mpmi": ("<=", 55.0),
        "tma_discarded_pct": ("<=", 34.0),
    },
    "nuclear/continuous_mc_godiva_4t": {
        "ipc": (">=", 2.95),
        "dtlb_mpki": ("<=", 1.50),
        "l1d_total_mpki": ("<=", 4.0),
        "memspec_mpmi": ("<=", 60.0),
        "tma_discarded_pct": ("<=", 34.0),
    },
    "ndgen/ndgen_kernels_pu241": {
        "ipc": (">=", 5.20),
        "dtlb_mpki": ("<=", 0.10),
        "l1d_total_mpki": ("<=", 2.5),
        "memspec_mpmi": ("<=", 20.0),
        "tma_discarded_pct": ("<=", 9.0),
    },
    "astro/astro_kerr_grrt": {
        "ipc": (">=", 2.35),
        "dtlb_mpki": ("<=", 0.10),
        "l1d_total_mpki": ("<=", 0.4),
        "memspec_mpmi": ("<=", 210.0),
        "tma_discarded_pct": ("<=", 12.0),
    },
    "astro/astro_galaxy_lbvh": {
        "ipc": (">=", 1.75),
        "dtlb_mpki": ("<=", 0.20),
        "l1d_load_mpki": ("<=", 3.8),
        "memspec_mpmi": ("<=", 15.0),
        "tma_discarded_pct": ("<=", 30.0),
    },
    "astro/astro_stars_bench": {
        "ipc": (">=", 2.65),
        "dtlb_mpki": ("<=", 0.10),
        "l1d_total_mpki": ("<=", 0.4),
        "memspec_mpmi": ("<=", 5.0),
        "tma_discarded_pct": ("<=", 8.0),
    },
}


def parse_args() -> argparse.Namespace:
    root = Path(__file__).resolve().parent.parent
    default_csv = root / "benchmarks" / "results_cpu" / "apple_m2" / "pmu" / "cpu_pmu_counters.csv"
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--csv",
        type=Path,
        default=default_csv,
        help="Path to cpu_pmu_counters.csv (default: locked Apple M2 Pass 3 baseline).",
    )
    parser.add_argument(
        "--allow-missing",
        action="store_true",
        help="Allow workloads from the threshold table to be absent (e.g. single-layer runs).",
    )
    return parser.parse_args()


def check_row(key: str, row: dict[str, str], rules: dict[str, tuple[str, float]]) -> list[str]:
    breaches: list[str] = []
    for col, (op, limit) in rules.items():
        raw = (row.get(col) or "").strip()
        if not raw:
            breaches.append(f"{key}: missing metric '{col}'")
            continue
        try:
            val = float(raw)
        except ValueError:
            breaches.append(f"{key}: non-numeric '{col}'={raw!r}")
            continue
        ok = (val >= limit) if op == ">=" else (val <= limit)
        if not ok:
            breaches.append(f"{key}: {col}={val:.3f} failed {op} {limit:.3f}")
    return breaches


def main() -> int:
    args = parse_args()
    if not args.csv.is_file():
        print(f"FAIL: missing PMU CSV {args.csv}", file=sys.stderr)
        return 1

    seen: dict[str, dict[str, str]] = {}
    with args.csv.open(newline="", encoding="utf-8") as fh:
        for row in csv.DictReader(fh):
            layer = (row.get("layer") or "").strip()
            workload = (row.get("workload") or "").strip()
            if layer and workload:
                seen[f"{layer}/{workload}"] = row

    breaches: list[str] = []
    checked = 0
    for key, rules in THRESHOLDS.items():
        row = seen.get(key)
        if row is None:
            if not args.allow_missing:
                breaches.append(f"{key}: missing workload row in {args.csv}")
            continue
        checked += 1
        breaches.extend(check_row(key, row, rules))

    if checked == 0:
        print(f"FAIL: 0 threshold rows matched in {args.csv}", file=sys.stderr)
        return 1

    if breaches:
        for msg in breaches:
            print(f"FAIL: {msg}", file=sys.stderr)
        print(f"CPU PMU thresholds: FAIL ({len(breaches)} breach(es), {checked}/{len(THRESHOLDS)} rows checked)")
        return 1

    print(f"CPU PMU thresholds: PASS ({checked}/{len(THRESHOLDS)} rows, 0 breaches)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
