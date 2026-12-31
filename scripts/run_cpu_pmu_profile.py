#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Cross-platform CPU hardware PMU profiler for the Atome ecosystem.

Backends:
  - macOS Apple Silicon (`xctrace`): runs `xcrun xctrace record --template "CPU Counters"`
    across 3 guided modes (`bottlenecks`, `l1d_miss_sampling`, `discarded_sampling`) without
    requiring `sudo`, parsing `MetricAggregationForProcess` (`is-precise == 1`) plus
    `kdebug-counters-with-time-sample` for exact hardware IPC (`FIXED_INSTRUCTIONS /
    FIXED_CYCLES`).
  - Linux (`perf`): runs `perf stat -x ,` with automatic event probing and graceful
    fallback when `perf_event_paranoid` restricts hardware counters.

Writes `<out-dir>/cpu_pmu_counters.csv` and `<out-dir>/cpu_pmu_report.md`.
"""

from __future__ import annotations

import argparse
import csv
import json
import os
import platform
import shutil
import subprocess
import sys
import tempfile
import time
import xml.etree.ElementTree as ET
from dataclasses import dataclass, field
from pathlib import Path

CSV_COLUMNS = [
    "layer",
    "workload",
    "bench_mode",
    "backend",
    "wall_ms",
    "cycles",
    "instructions",
    "ipc",
    "l1d_load_misses",
    "l1d_store_misses",
    "l1d_load_mpki",
    "l1d_store_mpki",
    "l1d_total_mpki",
    "dtlb_misses",
    "dtlb_mpki",
    "llc_misses",
    "llc_miss_pct",
    "branch_misses",
    "branch_cond_misses",
    "branch_other_misses",
    "branch_miss_pct",
    "branch_mpki",
    "mem_spec_flushes",
    "memspec_mpmi",
    "tma_useful_pct",
    "tma_processing_pct",
    "tma_delivery_pct",
    "tma_discarded_pct",
    "notes",
]

XCTRACE_MODES = ("bottlenecks", "l1d_miss_sampling", "discarded_sampling")

PERF_EVENT_SETS = [
    [
        "cycles",
        "instructions",
        "cache-references",
        "cache-misses",
        "L1-dcache-loads",
        "L1-dcache-load-misses",
        "L1-dcache-stores",
        "L1-dcache-store-misses",
        "dTLB-load-misses",
        "branches",
        "branch-misses",
    ],
    [
        "cycles",
        "instructions",
        "cache-references",
        "cache-misses",
        "L1-dcache-load-misses",
        "dTLB-load-misses",
        "branches",
        "branch-misses",
    ],
    [
        "cycles",
        "instructions",
        "cache-references",
        "cache-misses",
        "branches",
        "branch-misses",
    ],
    [
        "cycles",
        "instructions",
        "branches",
        "branch-misses",
    ],
]


@dataclass
class Workload:
    layer: str
    name: str
    cmd: list[str]
    cwd: Path | None = None
    notes: str = ""
    tmp_out_flag: str | None = None
    bench_mode: str = "fixed_work"


@dataclass
class PmuRow:
    layer: str
    workload: str
    backend: str
    bench_mode: str = "fixed_work"
    wall_ms: float = 0.0
    cycles: int = 0
    instructions: int = 0
    ipc: float = 0.0
    l1d_load_misses: int | None = None
    l1d_store_misses: int | None = None
    l1d_load_mpki: float | None = None
    l1d_store_mpki: float | None = None
    l1d_total_mpki: float | None = None
    dtlb_misses: int | None = None
    dtlb_mpki: float | None = None
    llc_misses: int | None = None
    llc_miss_pct: float | None = None
    branch_misses: int | None = None
    branch_cond_misses: int | None = None
    branch_other_misses: int | None = None
    branch_miss_pct: float | None = None
    branch_mpki: float | None = None
    mem_spec_flushes: int | None = None
    memspec_mpmi: float | None = None
    tma_useful_pct: float | None = None
    tma_processing_pct: float | None = None
    tma_delivery_pct: float | None = None
    tma_discarded_pct: float | None = None
    notes: str = ""
    extra: dict[str, str] = field(default_factory=dict)

    def to_csv_row(self) -> list[str]:
        def fi(v: int | None) -> str:
            return "" if v is None else str(v)

        def ff(v: float | None, nd: int = 3) -> str:
            return "" if v is None else f"{v:.{nd}f}"

        return [
            self.layer,
            self.workload,
            self.bench_mode,
            self.backend,
            f"{self.wall_ms:.1f}",
            str(self.cycles),
            str(self.instructions),
            f"{self.ipc:.3f}",
            fi(self.l1d_load_misses),
            fi(self.l1d_store_misses),
            ff(self.l1d_load_mpki, 3),
            ff(self.l1d_store_mpki, 3),
            ff(self.l1d_total_mpki, 3),
            fi(self.dtlb_misses),
            ff(self.dtlb_mpki, 3),
            fi(self.llc_misses),
            ff(self.llc_miss_pct, 2),
            fi(self.branch_misses),
            fi(self.branch_cond_misses),
            fi(self.branch_other_misses),
            ff(self.branch_miss_pct, 2),
            ff(self.branch_mpki, 3),
            fi(self.mem_spec_flushes),
            ff(self.memspec_mpmi, 2),
            ff(self.tma_useful_pct, 1),
            ff(self.tma_processing_pct, 1),
            ff(self.tma_delivery_pct, 1),
            ff(self.tma_discarded_pct, 1),
            self.notes,
        ]


def log_info(msg: str) -> None:
    print(f"[cpu_pmu] {msg}", flush=True)


def log_warn(msg: str) -> None:
    print(f"[cpu_pmu] WARN: {msg}", file=sys.stderr, flush=True)


def resolve_cargo_bench_exe(repo_dir: Path, pkg: str, bench: str, skip_build: bool) -> Path | None:
    """Resolve a Cargo benchmark binary path via `--no-run --message-format=json`."""
    if not (repo_dir / "Cargo.toml").is_file():
        return None
    cmd = [
        "cargo",
        "bench",
        "--no-run",
        "-p",
        pkg,
        "--bench",
        bench,
        "--message-format=json",
    ]
    if skip_build:
        env = os.environ.copy()
        target_dir = Path(env.get("CARGO_TARGET_DIR", repo_dir / "target"))
        cands = sorted(
            (target_dir / "release" / "deps").glob(f"{bench}-*"),
            key=lambda p: p.stat().st_mtime,
            reverse=True,
        )
        for cand in cands:
            if cand.is_file() and os.access(cand, os.X_OK) and cand.suffix == "":
                return cand
    proc = subprocess.run(
        cmd,
        cwd=repo_dir,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
    )
    if proc.returncode != 0:
        log_warn(f"Failed to locate bench {pkg}::{bench} in {repo_dir}: {proc.stderr.strip()[-300:]}")
        return None
    exe_path: Path | None = None
    for line in proc.stdout.splitlines():
        line = line.strip()
        if not line.startswith("{"):
            continue
        try:
            obj = json.loads(line)
        except json.JSONDecodeError:
            continue
        if (
            obj.get("reason") == "compiler-artifact"
            and obj.get("target", {}).get("name") == bench
            and obj.get("executable")
        ):
            exe_path = Path(obj["executable"])
    return exe_path if exe_path and exe_path.is_file() else None


def build_workloads(args: argparse.Namespace) -> list[Workload]:
    core_dir = Path(args.core_dir)
    mc_dir = Path(args.mc_dir)
    nuclear_dir = Path(args.nuclear_dir)
    ndgen_dir = Path(args.ndgen_dir)
    astro_dir = Path(args.astro_dir)
    results_dir = Path(args.results_dir)
    only = args.only
    skip_build = args.skip_build

    workloads: list[Workload] = []

    def want(layer: str) -> bool:
        return only == "all" or only == layer

    # Layer 1: atome-core (Criterion kernel_bench)
    if want("core"):
        if args.dry_run:
            kb = core_dir / "target" / "release" / "deps" / "kernel_bench-<hash>"
        else:
            kb = resolve_cargo_bench_exe(core_dir, "atome-kernel", "kernel_bench", skip_build)
        if kb is not None:
            for kname in (
                "csr_transpose",
                "pav_increasing_f64",
                "tdma_solve",
                "tdma_solve_batch4",
            ):
                workloads.append(
                    Workload(
                        layer="core",
                        name=kname,
                        cmd=[
                            str(kb),
                            f"^{kname}$",
                            "--bench",
                            "--measurement-time",
                            "0.6",
                            "--warm-up-time",
                            "0.1",
                        ],
                        cwd=core_dir,
                        notes="Criterion single-kernel",
                        bench_mode="fixed_time",
                    )
                )
        else:
            log_warn("Skipping core PMU workloads (kernel_bench binary unavailable)")

    # Layer 2: atome-mc (mc_cuda_bench host emulation)
    if want("mc"):
        if args.dry_run:
            mb = mc_dir / "target" / "release" / "deps" / "mc_cuda_bench-<hash>"
        else:
            mb = resolve_cargo_bench_exe(mc_dir, "atome-mc-cuda", "mc_cuda_bench", skip_build)
        if mb is not None:
            workloads.append(
                Workload(
                    layer="mc",
                    name="mc_cuda_bench_host",
                    cmd=[str(mb)],
                    cwd=mc_dir,
                    notes="ParticleBank + canonical reduce",
                )
            )
        else:
            log_warn("Skipping mc PMU workload (mc_cuda_bench binary unavailable)")

    # Layer 3: atome-nuclear & atome-continuous-mc
    if want("nuclear"):
        sfr_bin = Path(os.environ.get("CARGO_TARGET_DIR", results_dir / "target")) / "release" / "atome-sfr-bench"
        if not sfr_bin.is_file():
            sfr_bin = results_dir / "target" / "release" / "atome-sfr-bench"
        if args.dry_run or sfr_bin.is_file():
            for name, min_ms in (
                ("spmv", "600"),
                ("ic0", "600"),
                ("pcg", "600"),
                ("tdma", "400"),
            ):
                workloads.append(
                    Workload(
                        layer="nuclear",
                        name=f"{name}_fine",
                        cmd=[str(sfr_bin), "profile", "kernel", name, "--fine", "--min-ms", min_ms],
                        cwd=results_dir,
                        notes=f"Fine {name} kernel",
                        bench_mode="fixed_time",
                    )
                )
        else:
            log_warn(f"Missing {sfr_bin}; skipping nuclear kernel PMU workloads")

        mc_bin = Path(os.environ.get("CARGO_TARGET_DIR", nuclear_dir / "target")) / "release" / "atome-continuous-mc"
        if not mc_bin.is_file():
            mc_bin = nuclear_dir / "target" / "release" / "atome-continuous-mc"
        if args.dry_run or mc_bin.is_file():
            for thr in ("1", "4"):
                workloads.append(
                    Workload(
                        layer="nuclear",
                        name=f"continuous_mc_godiva_{thr}t",
                        cmd=[
                            str(mc_bin),
                            "run",
                            "--deck",
                            "icbep-godiva",
                            "--backend",
                            "cpu",
                            "--histories",
                            "200000",
                            "--batches",
                            "8",
                            "--inactive",
                            "2",
                            "--seed",
                            "42",
                            "--threads",
                            thr,
                            "--order",
                            "stable",
                            "--physics",
                            "ce",
                        ],
                        cwd=nuclear_dir,
                        notes=f"CE MC {thr}T 200k/batch",
                    )
                )
        else:
            log_warn(f"Missing {mc_bin}; skipping continuous-mc PMU workloads")

    # Layer 4: atome-ndgen (OxCaml native)
    if want("ndgen"):
        nd_bin = ndgen_dir / "_build" / "default" / "bench" / "bench_ndgen.exe"
        if args.dry_run or nd_bin.is_file():
            workloads.append(
                Workload(
                    layer="ndgen",
                    name="ndgen_kernels_pu241",
                    cmd=[
                        str(nd_bin),
                        "--fixtures",
                        str(ndgen_dir / "test" / "fixtures"),
                        "--min-ms",
                        "50",
                        "--samples",
                        "3",
                    ],
                    cwd=ndgen_dir,
                    notes="29 OxCaml kernels on Pu-241",
                    bench_mode="fixed_time",
                )
            )
        else:
            log_warn(f"Missing {nd_bin}; skipping ndgen PMU workload")

    # Layer 5: atome-astro (BH, Galaxy, Stars)
    if want("astro"):
        astro_bin = astro_dir / "target" / "release" / "atome-astro"
        gal_bin = astro_dir / "target" / "release" / "atome-galaxy"
        stars_bin = astro_dir / "target" / "release" / "atome-stars"
        if args.dry_run or astro_bin.is_file():
            workloads.append(
                Workload(
                    layer="astro",
                    name="astro_kerr_grrt",
                    cmd=[
                        str(astro_bin),
                        "--mode",
                        "kerr",
                        "--width",
                        "192",
                        "--height",
                        "108",
                        "--spp",
                        "2",
                        "--max-steps",
                        "400",
                    ],
                    cwd=astro_dir,
                    notes="Kerr GRRT 192x108 spp=2",
                    tmp_out_flag="--out-dir",
                )
            )
        if args.dry_run or gal_bin.is_file():
            workloads.append(
                Workload(
                    layer="astro",
                    name="astro_galaxy_lbvh",
                    cmd=[
                        str(gal_bin),
                        "--mode",
                        "spiral",
                        "--solver",
                        "lbvh",
                        "--particles",
                        "4096",
                        "--steps",
                        "4",
                        "--width",
                        "320",
                        "--height",
                        "180",
                    ],
                    cwd=astro_dir,
                    notes="LBVH spiral N=4096 steps=4",
                    tmp_out_flag="--out-dir",
                )
            )
        if args.dry_run or stars_bin.is_file():
            workloads.append(
                Workload(
                    layer="astro",
                    name="astro_stars_bench",
                    cmd=[str(stars_bin), "--mode", "bench"],
                    cwd=astro_dir,
                    notes="Track E Stars CPU bench",
                    tmp_out_flag="--out-dir",
                )
            )

    return workloads


def detect_backend(requested: str) -> str:
    if requested != "auto":
        return requested
    sys_name = platform.system()
    if sys_name == "Darwin" and shutil.which("xcrun"):
        chk = subprocess.run(
            ["xcrun", "--find", "xctrace"],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        if chk.returncode == 0:
            return "xctrace"
    if sys_name == "Linux" and shutil.which("perf"):
        return "perf"
    return "none"


def _parse_xctrace_trace(trace_path: Path) -> tuple[dict[str, int], dict[str, float], float]:
    """Parse MetricAggregationForProcess (precise only) and kdebug IPC from an xctrace trace."""
    xml_m = subprocess.check_output(
        [
            "xcrun",
            "xctrace",
            "export",
            "--input",
            str(trace_path),
            "--xpath",
            '/trace-toc/run[@number="1"]/data/table[@schema="MetricAggregationForProcess"]',
        ],
        stderr=subprocess.DEVNULL,
    )
    root = ET.fromstring(xml_m)
    refs: dict[str, str] = {}

    def resolve(el: ET.Element) -> str:
        if "id" in el.attrib:
            txt = el.text or ""
            refs[el.attrib["id"]] = txt
            return txt
        return refs.get(el.attrib.get("ref", ""), "")

    by_ts: dict[str, dict[str, tuple[int, float]]] = {}
    for row in root.findall(".//row"):
        ch = list(row)
        if len(ch) < 7:
            continue
        ts = resolve(ch[0])
        iv = int(resolve(ch[3]) or 0)
        dv = float(resolve(ch[4]) or 0.0)
        name = resolve(ch[5])
        prec = resolve(ch[6])
        if prec != "1":
            continue
        by_ts.setdefault(ts, {})[name] = (iv, dv)

    sums_int: dict[str, int] = {}
    wsum_dbl: dict[str, float] = {}
    wcyc: dict[str, int] = {}
    for d in by_ts.values():
        cyc = d.get("cycle", (0, 0.0))[0]
        for name, (iv, dv) in d.items():
            sums_int[name] = sums_int.get(name, 0) + iv
            if dv > 0.0 and cyc > 0:
                wsum_dbl[name] = wsum_dbl.get(name, 0.0) + dv * cyc
                wcyc[name] = wcyc.get(name, 0) + cyc

    avg_dbl = {k: (wsum_dbl[k] / wcyc[k]) for k in wsum_dbl if wcyc.get(k, 0) > 0}

    # Exact hardware IPC from kdebug-counters-with-time-sample (Timer Fired kind==0).
    ipc = 0.0
    try:
        xml_k = subprocess.check_output(
            [
                "xcrun",
                "xctrace",
                "export",
                "--input",
                str(trace_path),
                "--xpath",
                '/trace-toc/run[@number="1"]/data/table[@schema="kdebug-counters-with-time-sample"]',
            ],
            stderr=subprocess.DEVNULL,
        )
        kroot = ET.fromstring(xml_k)
        krefs: dict[str, str] = {}

        def kresolve(el: ET.Element) -> str:
            if "id" in el.attrib:
                txt = el.text or ""
                krefs[el.attrib["id"]] = txt
                return txt
            return krefs.get(el.attrib.get("ref", ""), "")

        last: dict[tuple[str, str], tuple[int, int, int]] = {}
        tot_dc = 0
        tot_di = 0
        for row in kroot.findall(".//row"):
            ch = list(row)
            if len(ch) < 8 or ch[7].tag == "sentinel" or ch[2].tag == "sentinel":
                continue
            t_ns = int(kresolve(ch[0]) or 0)
            thr = ch[1].attrib.get("id") or ch[1].attrib.get("ref") or ""
            core = kresolve(ch[2])
            kind = kresolve(ch[4])
            pmc_txt = kresolve(ch[7])
            if kind != "0" or not pmc_txt:
                continue
            parts = pmc_txt.split()
            if len(parts) < 2:
                continue
            c, ins = int(parts[0]), int(parts[1])
            key = (thr, core)
            prev = last.get(key)
            if (
                prev is not None
                and 0 < (t_ns - prev[0]) <= 2_500_000
                and c > prev[1]
                and ins > prev[2]
            ):
                tot_dc += c - prev[1]
                tot_di += ins - prev[2]
            last[key] = (t_ns, c, ins)
        if tot_dc > 0:
            ipc = tot_di / tot_dc
    except subprocess.CalledProcessError:
        ipc = 0.0

    return sums_int, avg_dbl, ipc


def run_xctrace_workload(wl: Workload, base_opts: dict) -> PmuRow:
    row = PmuRow(layer=wl.layer, workload=wl.name, backend="xctrace", notes=wl.notes)
    mode_results: dict[str, tuple[dict[str, int], dict[str, float], float, float]] = {}

    for mode in XCTRACE_MODES:
        with tempfile.TemporaryDirectory(prefix=f"atome_pmu_{wl.name}_") as td:
            td_path = Path(td)
            opt_path = td_path / "opts.json"
            trace_path = td_path / "run.trace"
            opts = json.loads(json.dumps(base_opts))
            opts["CPU Counters"]["selectedCountingMode"]["countingMode"] = mode
            opt_path.write_text(json.dumps(opts))

            cmd = list(wl.cmd)
            if wl.tmp_out_flag:
                out_sub = td_path / "wl_out"
                out_sub.mkdir(parents=True, exist_ok=True)
                cmd.extend([wl.tmp_out_flag, str(out_sub)])

            xctrace_cmd = [
                "xcrun",
                "xctrace",
                "record",
                "--template",
                "CPU Counters",
                "--recording-options",
                str(opt_path),
                "--output",
                str(trace_path),
                "--launch",
                "--",
                *cmd,
            ]
            t0 = time.perf_counter()
            proc: subprocess.CompletedProcess[str] | None = None
            for attempt in range(1, 4):
                shutil.rmtree(trace_path, ignore_errors=True)
                proc = subprocess.run(
                    xctrace_cmd,
                    cwd=wl.cwd,
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.PIPE,
                    text=True,
                )
                if proc.returncode == 0:
                    break
                if attempt < 3:
                    log_warn(
                        f"xctrace ({mode}) failed for {wl.name} "
                        f"(rc={proc.returncode}, attempt {attempt}/3); retrying..."
                    )
                    shutil.rmtree(trace_path, ignore_errors=True)
                    time.sleep(1.0)
            dt_ms = (time.perf_counter() - t0) * 1000.0
            assert proc is not None
            if proc.returncode != 0:
                raise RuntimeError(
                    f"xctrace ({mode}) failed for {wl.name} (rc={proc.returncode}): "
                    f"{proc.stderr.strip()[-400:]}"
                )
            ints, dbls, ipc = _parse_xctrace_trace(trace_path)
            mode_results[mode] = (ints, dbls, ipc, dt_ms)

    b_ints, b_dbls, b_ipc, b_ms = mode_results["bottlenecks"]
    l_ints, _, l_ipc, _ = mode_results["l1d_miss_sampling"]
    d_ints, _, d_ipc, _ = mode_results["discarded_sampling"]

    row.wall_ms = b_ms
    b_cyc = b_ints.get("cycle", 0)
    l_cyc = l_ints.get("cycle", 0)
    d_cyc = d_ints.get("cycle", 0)
    ipcs = [x for x in (b_ipc, l_ipc, d_ipc) if x > 0.0]
    row.ipc = sum(ipcs) / len(ipcs) if ipcs else 0.0
    row.cycles = b_cyc
    row.instructions = int(b_cyc * (b_ipc if b_ipc > 0 else row.ipc))

    # Top-Down pipeline breakdown (Apple Silicon guided bottleneck mode).
    t_use = b_dbls.get("useful", 0.0)
    t_pro = b_dbls.get("processing", 0.0)
    t_del = b_dbls.get("delivery", 0.0)
    t_dis = b_dbls.get("discarded", 0.0)
    t_tot = t_use + t_pro + t_del + t_dis
    if t_tot > 0.0:
        row.tma_useful_pct = 100.0 * t_use / t_tot
        row.tma_processing_pct = 100.0 * t_pro / t_tot
        row.tma_delivery_pct = 100.0 * t_del / t_tot
        row.tma_discarded_pct = 100.0 * t_dis / t_tot

    # L1D cache & dTLB misses (MPKI computed against that pass's hardware cycles * IPC).
    l_ins = l_cyc * (l_ipc if l_ipc > 0 else row.ipc)
    l1_ld = l_ints.get("l1d_load_miss", 0)
    l1_st = l_ints.get("l1d_store_miss", 0)
    dtlb = l_ints.get("l1d_tlb_miss", 0)
    row.bench_mode = wl.bench_mode
    row.l1d_load_misses = l1_ld
    row.l1d_store_misses = l1_st
    row.dtlb_misses = dtlb
    if l_ins > 0.0:
        row.l1d_load_mpki = 1000.0 * l1_ld / l_ins
        row.l1d_store_mpki = 1000.0 * l1_st / l_ins
        row.l1d_total_mpki = 1000.0 * (l1_ld + l1_st) / l_ins
        row.dtlb_mpki = 1000.0 * dtlb / l_ins

    # Branch mispredictions & memory-speculation flushes.
    d_ins = d_cyc * (d_ipc if d_ipc > 0 else row.ipc)
    br_tot = d_ints.get("discarded_branch", 0)
    br_cond = d_ints.get("discarded_cond_branch", 0)
    br_other = d_ints.get("discarded_other_branch", 0)
    mem_spec = d_ints.get("discarded_memory", 0)
    row.branch_misses = br_tot
    row.branch_cond_misses = br_cond
    row.branch_other_misses = br_other
    row.mem_spec_flushes = mem_spec
    if d_ins > 0.0:
        row.branch_mpki = 1000.0 * br_tot / d_ins
        row.memspec_mpmi = 1.0e6 * mem_spec / d_ins

    return row


def probe_perf_events() -> list[str] | None:
    for ev_list in PERF_EVENT_SETS:
        proc = subprocess.run(
            ["perf", "stat", "-x", ",", "-e", ",".join(ev_list), "--", "true"],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.PIPE,
            text=True,
        )
        if proc.returncode == 0:
            supported = []
            for line in proc.stderr.splitlines():
                parts = line.split(",")
                if len(parts) < 3:
                    continue
                val, ev = parts[0].strip(), parts[2].strip()
                if val in ("<not supported>",):
                    continue
                supported.append(ev)
            if supported:
                return ev_list
        elif "permission" in proc.stderr.lower() or "paranoid" in proc.stderr.lower():
            log_warn(f"perf_event_paranoid blocks PMU counters: {proc.stderr.strip()}")
            return None
    return None


def _parse_perf_num(s: str) -> int | None:
    t = s.strip().replace(",", "").replace(" ", "")
    if not t or t.startswith("<"):
        return None
    try:
        return int(float(t))
    except ValueError:
        return None


def run_perf_workload(wl: Workload, events: list[str]) -> PmuRow:
    row = PmuRow(
        layer=wl.layer,
        workload=wl.name,
        backend="perf",
        bench_mode=wl.bench_mode,
        notes=wl.notes,
    )
    with tempfile.TemporaryDirectory(prefix=f"atome_perf_{wl.name}_") as td:
        cmd = list(wl.cmd)
        if wl.tmp_out_flag:
            out_sub = Path(td) / "wl_out"
            out_sub.mkdir(parents=True, exist_ok=True)
            cmd.extend([wl.tmp_out_flag, str(out_sub)])

        perf_cmd = ["perf", "stat", "-x", ",", "-e", ",".join(events), "--", *cmd]
        t0 = time.perf_counter()
        proc = subprocess.run(
            perf_cmd,
            cwd=wl.cwd,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.PIPE,
            text=True,
        )
        row.wall_ms = (time.perf_counter() - t0) * 1000.0
        if proc.returncode != 0:
            raise RuntimeError(
                f"perf stat failed for {wl.name} (rc={proc.returncode}): "
                f"{proc.stderr.strip()[-400:]}"
            )
        vals: dict[str, int] = {}
        for line in proc.stderr.splitlines():
            parts = line.split(",")
            if len(parts) < 3:
                continue
            num = _parse_perf_num(parts[0])
            ev = parts[2].strip().split(":")[0]
            if num is not None:
                vals[ev] = num

    cyc = vals.get("cycles", 0)
    ins = vals.get("instructions", 0)
    row.cycles = cyc
    row.instructions = ins
    row.ipc = (ins / cyc) if cyc > 0 else 0.0

    l1_ld = vals.get("L1-dcache-load-misses")
    l1_st = vals.get("L1-dcache-store-misses")
    dtlb = vals.get("dTLB-load-misses")
    cache_ref = vals.get("cache-references")
    llc_miss = vals.get("cache-misses")
    branches = vals.get("branches")
    br_miss = vals.get("branch-misses")

    row.l1d_load_misses = l1_ld
    row.l1d_store_misses = l1_st
    row.dtlb_misses = dtlb
    row.llc_misses = llc_miss
    row.branch_misses = br_miss

    if ins > 0:
        if l1_ld is not None:
            row.l1d_load_mpki = 1000.0 * l1_ld / ins
            row.l1d_store_mpki = 1000.0 * (l1_st or 0) / ins
            row.l1d_total_mpki = 1000.0 * (l1_ld + (l1_st or 0)) / ins
        if dtlb is not None:
            row.dtlb_mpki = 1000.0 * dtlb / ins
        if br_miss is not None:
            row.branch_mpki = 1000.0 * br_miss / ins
    if cache_ref and llc_miss is not None and cache_ref > 0:
        row.llc_miss_pct = 100.0 * llc_miss / cache_ref
    if branches and br_miss is not None and branches > 0:
        row.branch_miss_pct = 100.0 * br_miss / branches
    return row


def write_outputs(out_dir: Path, rows: list[PmuRow], backend: str) -> None:
    out_dir.mkdir(parents=True, exist_ok=True)
    csv_path = out_dir / "cpu_pmu_counters.csv"
    with csv_path.open("w", newline="") as f:
        w = csv.writer(f)
        w.writerow(CSV_COLUMNS)
        for r in rows:
            w.writerow(r.to_csv_row())

    def fmt_opt(v: float | int | None, fmt: str = "{:.2f}") -> str:
        return "—" if v is None else fmt.format(v)

    md = [
        "# Atome CPU Hardware PMU Profile",
        "",
        f"- **Backend:** `{backend}` (`{platform.system()} {platform.machine()}`)",
        "",
        "| Layer | Workload | Mode | Wall (ms) | IPC | L1D Ld / St / Tot MPKI | dTLB MPKI | Branch MPKI | MemSpec (Raw / MPMI) | TMA (Use / Proc / Del / Disc %) |",
        "| :--- | :--- | :---: | ---: | ---: | :---: | ---: | ---: | :---: | :---: |",
    ]
    for r in rows:
        l1_col = (
            f"{fmt_opt(r.l1d_load_mpki, '{:.2f}')} / "
            f"{fmt_opt(r.l1d_store_mpki, '{:.2f}')} / "
            f"{fmt_opt(r.l1d_total_mpki, '{:.2f}')}"
        )
        ms_col = (
            f"{fmt_opt(r.mem_spec_flushes, '{:,}')} / "
            f"{fmt_opt(r.memspec_mpmi, '{:.1f}')}"
        )
        tma = (
            f"{r.tma_useful_pct:.1f} / {r.tma_processing_pct:.1f} / {r.tma_delivery_pct:.1f} / {r.tma_discarded_pct:.1f}"
            if r.tma_useful_pct is not None
            else "—"
        )
        md.append(
            f"| `{r.layer}` | `{r.workload}` | `{r.bench_mode}` | {r.wall_ms:.0f} | **{r.ipc:.2f}** | "
            f"{l1_col} | {fmt_opt(r.dtlb_mpki, '{:.3f}')} | "
            f"{fmt_opt(r.branch_mpki, '{:.3f}')} | {ms_col} | {tma} |"
        )
    md.append("")
    if backend == "xctrace":
        md.append(
            "_Note: Apple Silicon `xctrace` reports `l1d_load_miss`/`l1d_store_miss`/`l1d_tlb_miss` "
            "and `discarded_branch` (`discarded_cond_branch` + `discarded_other_branch`) directly; "
            "LLC miss % and total dynamic branch count are Linux `perf`-only counters._"
        )
        md.append("")
    md_path = out_dir / "cpu_pmu_report.md"
    md_path.write_text("\n".join(md) + "\n")
    log_info(f"Wrote {len(rows)} PMU rows -> {csv_path}")
    log_info(f"Wrote PMU report -> {md_path}")
    print("\n" + "\n".join(md[4:]))


def parse_args() -> argparse.Namespace:
    default_org = Path(__file__).resolve().parents[2]
    p = argparse.ArgumentParser(description="Atome cross-platform CPU hardware PMU profiler")
    p.add_argument("--backend", choices=["auto", "xctrace", "perf"], default="auto")
    p.add_argument("--out-dir", required=True)
    p.add_argument(
        "--only",
        choices=["all", "core", "mc", "nuclear", "ndgen", "astro"],
        default="all",
    )
    p.add_argument("--core-dir", default=str(default_org / "atome-core"))
    p.add_argument("--mc-dir", default=str(default_org / "atome-mc"))
    p.add_argument("--nuclear-dir", default=str(default_org / "atome-nuclear"))
    p.add_argument("--ndgen-dir", default=str(default_org / "atome-ndgen"))
    p.add_argument("--astro-dir", default=str(default_org / "atome-astro"))
    p.add_argument("--results-dir", default=str(default_org / "atome-results"))
    p.add_argument("--skip-build", action="store_true")
    p.add_argument("--check-thresholds", action="store_true")
    p.add_argument("--dry-run", action="store_true")
    return p.parse_args()


def main() -> int:
    args = parse_args()
    backend = detect_backend(args.backend)
    workloads = build_workloads(args)

    if args.dry_run:
        print(f"=== DRY RUN: CPU Hardware PMU Profiler (backend={backend}, only={args.only}) ===")
        for wl in workloads:
            print(f"  [{wl.layer:<7}] {wl.name:<26} cmd={' '.join(wl.cmd)}")
        print(f"Total workloads: {len(workloads)} -> {Path(args.out_dir) / 'cpu_pmu_counters.csv'}")
        return 0

    if backend == "none":
        log_warn("Neither macOS xctrace nor Linux perf found; skipping hardware PMU capture.")
        return 0

    if not workloads:
        log_warn("No runnable workloads matched selection.")
        return 0

    rows: list[PmuRow] = []
    if backend == "xctrace":
        base_opts = json.loads(
            subprocess.check_output(
                ["xcrun", "xctrace", "record", "--template", "CPU Counters", "--show-recording-options"],
                stderr=subprocess.DEVNULL,
            )
        )
        for i, wl in enumerate(workloads, 1):
            log_info(f"[{i}/{len(workloads)}] xctrace 3-mode PMU: {wl.layer}/{wl.name}")
            row = run_xctrace_workload(wl, base_opts)
            log_info(
                f"    IPC={row.ipc:.2f}  L1D_ld={row.l1d_load_mpki or 0:.2f} MPKI  "
                f"L1D_tot={row.l1d_total_mpki or 0:.2f} MPKI  dTLB={row.dtlb_mpki or 0:.2f} MPKI  "
                f"BrMiss={row.branch_mpki or 0:.2f} MPKI  "
                f"TMA={row.tma_useful_pct or 0:.1f}/{row.tma_processing_pct or 0:.1f}/"
                f"{row.tma_delivery_pct or 0:.1f}/{row.tma_discarded_pct or 0:.1f}%"
            )
            rows.append(row)
    elif backend == "perf":
        events = probe_perf_events()
        if not events:
            log_warn("perf PMU counters unavailable (check kernel.perf_event_paranoid); skipping gracefully.")
            return 0
        log_info(f"Using perf events: {','.join(events)}")
        for i, wl in enumerate(workloads, 1):
            log_info(f"[{i}/{len(workloads)}] perf stat: {wl.layer}/{wl.name}")
            row = run_perf_workload(wl, events)
            log_info(
                f"    IPC={row.ipc:.2f}  L1D_ld={row.l1d_load_mpki or 0:.2f} MPKI  "
                f"LLC_miss={row.llc_miss_pct or 0:.2f}%  BrMiss={row.branch_mpki or 0:.2f} MPKI"
            )
            rows.append(row)

    write_outputs(Path(args.out_dir), rows, backend)
    if args.check_thresholds:
        checker = Path(__file__).resolve().parent / "check_cpu_pmu_thresholds.py"
        csv_path = Path(args.out_dir) / "cpu_pmu_counters.csv"
        rc = subprocess.call(
            [sys.executable, str(checker), "--csv", str(csv_path), "--allow-missing"]
        )
        if rc != 0:
            return rc
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
