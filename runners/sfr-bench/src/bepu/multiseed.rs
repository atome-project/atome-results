// SPDX-License-Identifier: MIT

//! Cross-seed stability aggregator for multi-seed `BEPU` steady-state ensembles
//! (`atome-cli bepu-multiseed-report <parent_dir> [--out <dir>]`).
//!
//! Discovers completed per-seed directories matching either
//! `<parent_dir>/seed_*/{summary.csv,replicas.csv}` (`bepu-hero`) or
//! `<parent_dir>/seed_*/steady/{summary.csv,replicas.csv}` (`bepu-bench --stages steady`),
//! and aggregates:
//! - `multiseed_stability.csv` (across-seed min/median/max of mean, std, one-sided and
//!   two-sided Wilks 95/95 limits, plus pooled moments across all `R * N` replicas),
//! - `multiseed_crossings.csv` (per-seed MOX solidus crossing counts + pooled exact
//!   Clopper–Pearson 95% binomial CI),
//! - `multiseed_spearman_stability.csv` (per-input Spearman stability, exact Student-`t`
//!   Benjamini–Hochberg `q <= 0.05` and Bonferroni survival counts, and top-5/top-10
//!   pairwise Jaccard overlap across seeds),
//! - `multiseed_report.txt` (human-readable summary).

use std::collections::{BTreeMap, BTreeSet};
use std::fmt::Write as _;
use std::fs;
use std::path::{Path, PathBuf};
use std::process::ExitCode;

use atome_kernel::cast::usize_to_f64;

use crate::bepu::steady::OUTPUTS;

// - constants section                                                                - //
/// CLI usage string for `bepu-multiseed-report`.
const MULTISEED_USAGE: &str =
    "usage: atome-cli bepu-multiseed-report <parent_dir> [--out <dir>]";
/// Nominal family-wise / false-discovery-rate significance level.
const ALPHA: f64 = 0.05;

// - data structures section                                                          - //
/// Parsed rows of one seed's `summary.csv`.
#[derive(Clone, Debug)]
struct SeedOutputRow {
    n_replicas: usize,
    mean: f64,
    std: f64,
    lower_95_95: f64,
    upper_95_95: f64,
    two_sided_lower: f64,
    two_sided_upper: f64,
    spearman: BTreeMap<String, f64>,
}

/// Complete parsed output of one completed seed run.
#[derive(Clone, Debug)]
struct SeedData {
    seed: u64,
    dir: PathBuf,
    summary: BTreeMap<String, SeedOutputRow>,
    melt_margins: Vec<f64>,
    t_fuel_peaks: Vec<f64>,
    pooled_outputs: BTreeMap<String, Vec<f64>>,
}

/// Aggregated report summary returned by [`run_multiseed_report`].
#[derive(Clone, Debug)]
pub(crate) struct MultiseedSummary {
    pub(crate) n_seeds: usize,
    pub(crate) total_replicas: usize,
    pub(crate) total_crossings: usize,
    pub(crate) cp_lower: f64,
    pub(crate) cp_upper: f64,
}

// - math helpers section                                                             - //
/// Natural logarithm of the Gamma function via Lanczos approximation (`g = 7`, 9 terms).
fn ln_gamma(z: f64) -> f64 {
    const COEFFS: [f64; 9] = [
        0.999_999_999_999_809_9,
        676.520_368_121_885_1,
        -1_259.139_216_722_402_8,
        771.323_428_777_653_1,
        -176.615_029_162_140_6,
        12.507_343_278_686_905,
        -0.138_571_095_265_720_12,
        9.984_369_578_019_572e-6,
        1.505_632_735_149_311_6e-7,
    ];
    if z < 0.5 {
        return std::f64::consts::PI.ln()
            - (std::f64::consts::PI * z).sin().ln()
            - ln_gamma(1.0 - z);
    }
    let zm = z - 1.0;
    let mut x = COEFFS[0];
    for (i, &c) in COEFFS.iter().enumerate().skip(1) {
        x += c / (zm + usize_to_f64(i));
    }
    let t = zm + 7.5;
    0.5 * (2.0 * std::f64::consts::PI).ln() + (zm + 0.5) * t.ln() - t + x.ln()
}

/// Lentz continued fraction evaluation for the regularized incomplete beta function.
fn betacf(a: f64, b: f64, x: f64) -> f64 {
    const MAX_IT: usize = 200;
    const EPS: f64 = 1.0e-14;
    const FPMIN: f64 = 1.0e-300;
    let qab = a + b;
    let qap = a + 1.0;
    let qam = a - 1.0;
    let mut c = 1.0_f64;
    let mut d = 1.0 - qab * x / qap;
    if d.abs() < FPMIN {
        d = FPMIN;
    }
    d = 1.0 / d;
    let mut h = d;
    for m in 1..=MAX_IT {
        let mf = usize_to_f64(m);
        let m2 = 2.0 * mf;
        let aa_even = mf * (b - mf) * x / ((qam + m2) * (a + m2));
        d = 1.0 + aa_even * d;
        if d.abs() < FPMIN {
            d = FPMIN;
        }
        c = 1.0 + aa_even / c;
        if c.abs() < FPMIN {
            c = FPMIN;
        }
        d = 1.0 / d;
        h *= d * c;
        let aa_odd = -(a + mf) * (qab + mf) * x / ((a + m2) * (qap + m2));
        d = 1.0 + aa_odd * d;
        if d.abs() < FPMIN {
            d = FPMIN;
        }
        c = 1.0 + aa_odd / c;
        if c.abs() < FPMIN {
            c = FPMIN;
        }
        d = 1.0 / d;
        let del = d * c;
        h *= del;
        if (del - 1.0).abs() < EPS {
            break;
        }
    }
    h
}

/// Regularized incomplete beta function `I_x(a, b)` for `a > 0`, `b > 0`, `x in [0, 1]`.
fn reg_incomplete_beta(a: f64, b: f64, x: f64) -> f64 {
    if x <= 0.0 {
        return 0.0;
    }
    if x >= 1.0 {
        return 1.0;
    }
    let ln_bt =
        ln_gamma(a + b) - ln_gamma(a) - ln_gamma(b) + a * x.ln() + b * (1.0 - x).ln();
    let bt = ln_bt.exp();
    if x < (a + 1.0) / (a + b + 2.0) {
        bt * betacf(a, b, x) / a
    } else {
        1.0 - bt * betacf(b, a, 1.0 - x) / b
    }
}

/// Exact two-sided Student-`t` `p`-value from Spearman rank correlation `r` and sample size `n`.
fn spearman_two_sided_p(r: f64, n: usize) -> f64 {
    if !r.is_finite() || n <= 2 {
        return 1.0;
    }
    if r.abs() >= 1.0 - 1.0e-15 {
        return 0.0;
    }
    let df = usize_to_f64(n - 2);
    let t2 = (r * r * df) / (1.0 - r * r);
    let x = df / (df + t2);
    reg_incomplete_beta(0.5 * df, 0.5, x).clamp(0.0, 1.0)
}

/// Inverts `I_x(a, b) = target` on `[0, 1]` by bisection to `1e-12`.
fn inv_reg_incomplete_beta(a: f64, b: f64, target: f64) -> f64 {
    let mut lo = 0.0_f64;
    let mut hi = 1.0_f64;
    for _ in 0..80 {
        let mid = f64::midpoint(lo, hi);
        if reg_incomplete_beta(a, b, mid) < target {
            lo = mid;
        } else {
            hi = mid;
        }
        if hi - lo < 1.0e-12 {
            break;
        }
    }
    f64::midpoint(lo, hi)
}

/// Exact Clopper–Pearson `(1 - alpha)` binomial confidence interval `(lower, upper)`.
fn clopper_pearson_ci(k: usize, n: usize, alpha: f64) -> (f64, f64) {
    if n == 0 {
        return (0.0, 1.0);
    }
    let half = 0.5 * alpha;
    let lo = if k == 0 {
        0.0
    } else {
        inv_reg_incomplete_beta(usize_to_f64(k), usize_to_f64(n - k + 1), half)
    };
    let hi = if k >= n {
        1.0
    } else {
        inv_reg_incomplete_beta(usize_to_f64(k + 1), usize_to_f64(n - k), 1.0 - half)
    };
    (lo, hi)
}

/// Benjamini–Hochberg FDR (`q <= alpha`) boolean pass mask for `p_vals`.
pub(crate) fn benjamini_hochberg_mask(p_vals: &[f64], alpha: f64) -> Vec<bool> {
    let m = p_vals.len();
    let mut mask = vec![false; m];
    if m == 0 {
        return mask;
    }
    let mut order: Vec<usize> = (0..m).collect();
    order.sort_by(|&a, &b| p_vals[a].total_cmp(&p_vals[b]));
    let mf = usize_to_f64(m);
    let mut max_pass = None;
    for (rank0, &idx) in order.iter().enumerate() {
        let thresh = (usize_to_f64(rank0 + 1) / mf) * alpha;
        if p_vals[idx] <= thresh {
            max_pass = Some(rank0);
        }
    }
    if let Some(k) = max_pass {
        for &idx in &order[..=k] {
            mask[idx] = true;
        }
    }
    mask
}

// - stats helpers section                                                            - //
/// Computes `(min, median, max)` over finite values of `xs`.
fn min_med_max(xs: &[f64]) -> (f64, f64, f64) {
    let mut v: Vec<f64> = xs.iter().copied().filter(|x| x.is_finite()).collect();
    if v.is_empty() {
        return (f64::NAN, f64::NAN, f64::NAN);
    }
    v.sort_by(f64::total_cmp);
    let n = v.len();
    let med = if n % 2 == 1 {
        v[n / 2]
    } else {
        f64::midpoint(v[n / 2 - 1], v[n / 2])
    };
    (v[0], med, v[n - 1])
}

/// Computes `(mean, sample_std, min, max)` over finite values of `xs`.
fn pooled_moments(xs: &[f64]) -> (f64, f64, f64, f64) {
    let v: Vec<f64> = xs.iter().copied().filter(|x| x.is_finite()).collect();
    if v.is_empty() {
        return (f64::NAN, f64::NAN, f64::NAN, f64::NAN);
    }
    let nf = usize_to_f64(v.len());
    let mean = v.iter().sum::<f64>() / nf;
    let var = if v.len() > 1 {
        v.iter().map(|&x| (x - mean) * (x - mean)).sum::<f64>()
            / usize_to_f64(v.len() - 1)
    } else {
        0.0
    };
    let mn = v.iter().copied().fold(f64::INFINITY, f64::min);
    let mx = v.iter().copied().fold(f64::NEG_INFINITY, f64::max);
    (mean, var.sqrt(), mn, mx)
}

/// Mean pairwise Jaccard overlap of the top-`k` inputs (by `|r_s|`) across seeds.
fn mean_top_k_jaccard(per_seed_ranks: &[BTreeMap<String, f64>], k: usize) -> f64 {
    if per_seed_ranks.len() < 2 {
        return 1.0;
    }
    let sets: Vec<BTreeSet<String>> = per_seed_ranks
        .iter()
        .map(|m| {
            let mut items: Vec<(&String, f64)> =
                m.iter().map(|(n, &r)| (n, r.abs())).collect();
            items.sort_by(|a, b| b.1.total_cmp(&a.1));
            items.into_iter().take(k).map(|(n, _)| n.clone()).collect()
        })
        .collect();
    let mut sum = 0.0_f64;
    let mut pairs = 0_usize;
    for i in 0..sets.len() {
        for j in (i + 1)..sets.len() {
            let inter = sets[i].intersection(&sets[j]).count();
            let uni = sets[i].union(&sets[j]).count();
            if uni > 0 {
                sum += usize_to_f64(inter) / usize_to_f64(uni);
                pairs += 1;
            }
        }
    }
    if pairs > 0 {
        sum / usize_to_f64(pairs)
    } else {
        1.0
    }
}

// - csv parsing section                                                              - //
/// Parses `summary.csv` returning `(seed, output -> SeedOutputRow)`.
fn parse_summary_csv(
    path: &Path,
) -> Result<(u64, BTreeMap<String, SeedOutputRow>), String> {
    let text = fs::read_to_string(path)
        .map_err(|e| format!("read '{}': {e}", path.display()))?;
    let mut lines = text.lines().filter(|l| !l.trim().is_empty());
    let hdr_line = lines
        .next()
        .ok_or_else(|| format!("empty summary '{}'", path.display()))?;
    let hdr: Vec<&str> = hdr_line.split(',').map(str::trim).collect();
    let col = |name: &str| {
        hdr.iter()
            .position(|&h| h == name)
            .ok_or_else(|| format!("missing column '{name}' in '{}'", path.display()))
    };
    let c_out = col("output")?;
    let c_n = col("n_replicas")?;
    let c_seed = col("seed")?;
    let c_mean = col("mean")?;
    let c_std = col("std")?;
    let c_lo1 = col("lower_95_95")?;
    let c_hi1 = col("upper_95_95")?;
    let c_lo2 = hdr.iter().position(|&h| h == "two_sided_lower_95_95");
    let c_hi2 = hdr.iter().position(|&h| h == "two_sided_upper_95_95");
    let sp_cols: Vec<(usize, String)> = hdr
        .iter()
        .enumerate()
        .filter_map(|(i, &h)| {
            h.strip_prefix("spearman_").map(|name| (i, name.to_owned()))
        })
        .collect();
    let mut seed_opt: Option<u64> = None;
    let mut map = BTreeMap::new();
    for line in lines {
        let cols: Vec<&str> = line.split(',').map(str::trim).collect();
        if cols.len() <= c_hi1 {
            continue;
        }
        let out_name = cols[c_out].to_owned();
        let seed_v = cols[c_seed].parse::<u64>().map_err(|e| {
            format!("bad seed '{}' in '{}': {e}", cols[c_seed], path.display())
        })?;
        seed_opt = Some(seed_opt.unwrap_or(seed_v));
        let pf = |idx: usize| {
            cols.get(idx)
                .and_then(|s| s.parse::<f64>().ok())
                .unwrap_or(f64::NAN)
        };
        let n_rep = cols[c_n].parse::<usize>().unwrap_or(0);
        let mut spearman = BTreeMap::new();
        for (idx, name) in &sp_cols {
            let v = pf(*idx);
            if v.is_finite() {
                spearman.insert(name.clone(), v);
            }
        }
        map.insert(
            out_name,
            SeedOutputRow {
                n_replicas: n_rep,
                mean: pf(c_mean),
                std: pf(c_std),
                lower_95_95: pf(c_lo1),
                upper_95_95: pf(c_hi1),
                two_sided_lower: c_lo2.map_or(f64::NAN, pf),
                two_sided_upper: c_hi2.map_or(f64::NAN, pf),
                spearman,
            },
        );
    }
    let seed = seed_opt.ok_or_else(|| format!("no data rows in '{}'", path.display()))?;
    Ok((seed, map))
}

/// Parsed output vectors extracted from one seed's `replicas.csv`.
type ParsedReplicas = (Vec<f64>, Vec<f64>, BTreeMap<String, Vec<f64>>);

/// Parses `replicas.csv` returning `(melt_margins, t_fuel_peaks, output -> values)`.
fn parse_replicas_csv(path: &Path) -> Result<ParsedReplicas, String> {
    let text = fs::read_to_string(path)
        .map_err(|e| format!("read '{}': {e}", path.display()))?;
    let mut lines = text.lines().filter(|l| !l.trim().is_empty());
    let hdr_line = lines
        .next()
        .ok_or_else(|| format!("empty replicas '{}'", path.display()))?;
    let hdr: Vec<&str> = hdr_line.split(',').map(str::trim).collect();
    let out_cols: Vec<(usize, String)> = OUTPUTS
        .iter()
        .filter_map(|&name| {
            hdr.iter()
                .position(|&h| h == name)
                .map(|i| (i, name.to_owned()))
        })
        .collect();
    let mut pooled: BTreeMap<String, Vec<f64>> = out_cols
        .iter()
        .map(|(_, n)| (n.clone(), Vec::new()))
        .collect();
    for line in lines {
        let cols: Vec<&str> = line.split(',').map(str::trim).collect();
        for (idx, name) in &out_cols {
            if let Some(v) = cols.get(*idx).and_then(|s| s.parse::<f64>().ok())
                && v.is_finite()
                && let Some(dst) = pooled.get_mut(name)
            {
                dst.push(v);
            }
        }
    }
    let mm = pooled.get("melt_margin_k").cloned().unwrap_or_default();
    let tf = pooled.get("t_fuel_peak_k").cloned().unwrap_or_default();
    Ok((mm, tf, pooled))
}

/// Discovers completed per-seed directories under `parent_dir`, sorted by seed.
fn discover_seed_dirs(parent_dir: &Path) -> Result<Vec<SeedData>, String> {
    let entries = fs::read_dir(parent_dir)
        .map_err(|e| format!("read_dir '{}': {e}", parent_dir.display()))?;
    let mut found = Vec::new();
    for ent in entries {
        let path = ent.map_err(|e| format!("dir entry: {e}"))?.path();
        if !path.is_dir() {
            continue;
        }
        let name = path.file_name().and_then(|s| s.to_str()).unwrap_or("");
        if !name.starts_with("seed_") {
            continue;
        }
        let cand_direct = (path.join("summary.csv"), path.join("replicas.csv"));
        let cand_steady = (
            path.join("steady").join("summary.csv"),
            path.join("steady").join("replicas.csv"),
        );
        let (sum_p, rep_p) = if cand_direct.0.is_file() && cand_direct.1.is_file() {
            cand_direct
        } else if cand_steady.0.is_file() && cand_steady.1.is_file() {
            cand_steady
        } else {
            continue;
        };
        let (seed, summary) = parse_summary_csv(&sum_p)?;
        let (melt_margins, t_fuel_peaks, pooled_outputs) = parse_replicas_csv(&rep_p)?;
        found.push(SeedData {
            seed,
            dir: path,
            summary,
            melt_margins,
            t_fuel_peaks,
            pooled_outputs,
        });
    }
    found.sort_by_key(|d| (d.seed, d.dir.clone()));
    if found.is_empty() {
        return Err(format!(
            "no completed seed_* directories with summary.csv + replicas.csv under '{}'",
            parent_dir.display()
        ));
    }
    Ok(found)
}

// - report writer section                                                            - //
/// Runs cross-seed aggregation over `parent_dir` and writes CSV/text outputs to `out_dir`.
///
/// # Errors
/// Returns an error if no valid seed directories exist or any file read/write fails.
#[allow(
    clippy::too_many_lines,
    reason = "writes stability, crossings, Spearman FDR, and text report files"
)]
pub(crate) fn run_multiseed_report(
    parent_dir: &Path,
    out_dir: &Path,
) -> Result<MultiseedSummary, String> {
    let seeds = discover_seed_dirs(parent_dir)?;
    fs::create_dir_all(out_dir)
        .map_err(|e| format!("mkdir '{}': {e}", out_dir.display()))?;
    let n_seeds = seeds.len();

    // 1. multiseed_stability.csv
    let mut stab = String::from(
        "output,n_seeds,total_replicas,mean_min,mean_med,mean_max,std_min,std_med,std_max,lo1_min,lo1_med,lo1_max,hi1_min,hi1_med,hi1_max,lo2_min,lo2_med,lo2_max,hi2_min,hi2_med,hi2_max,pooled_mean,pooled_std,pooled_min,pooled_max\n",
    );
    let mut rep_txt = format!(
        "ATOME Multi-Seed BEPU Stability Report\n======================================\nSeeds ({n_seeds}): {}\n\n",
        seeds
            .iter()
            .map(|s| format!("0x{:08X} ({})", s.seed, s.seed))
            .collect::<Vec<_>>()
            .join(", ")
    );
    for &out_name in &OUTPUTS {
        let rows: Vec<&SeedOutputRow> = seeds
            .iter()
            .filter_map(|s| s.summary.get(out_name))
            .collect();
        if rows.is_empty() {
            continue;
        }
        let tot_rep: usize = rows.iter().map(|r| r.n_replicas).sum();
        let (m0, m1, m2) = min_med_max(&rows.iter().map(|r| r.mean).collect::<Vec<_>>());
        let (s0, s1, s2) = min_med_max(&rows.iter().map(|r| r.std).collect::<Vec<_>>());
        let (l10, l11, l12) =
            min_med_max(&rows.iter().map(|r| r.lower_95_95).collect::<Vec<_>>());
        let (h10, h11, h12) =
            min_med_max(&rows.iter().map(|r| r.upper_95_95).collect::<Vec<_>>());
        let (l20, l21, l22) =
            min_med_max(&rows.iter().map(|r| r.two_sided_lower).collect::<Vec<_>>());
        let (h20, h21, h22) =
            min_med_max(&rows.iter().map(|r| r.two_sided_upper).collect::<Vec<_>>());
        let mut all_vals = Vec::with_capacity(tot_rep);
        for s in &seeds {
            if let Some(vs) = s.pooled_outputs.get(out_name) {
                all_vals.extend_from_slice(vs);
            }
        }
        let (pm, ps, pmin, pmax) = pooled_moments(&all_vals);
        let _ = writeln!(
            stab,
            "{out_name},{n_seeds},{tot_rep},{m0:.8e},{m1:.8e},{m2:.8e},{s0:.8e},{s1:.8e},{s2:.8e},{l10:.8e},{l11:.8e},{l12:.8e},{h10:.8e},{h11:.8e},{h12:.8e},{l20:.8e},{l21:.8e},{l22:.8e},{h20:.8e},{h21:.8e},{h22:.8e},{pm:.8e},{ps:.8e},{pmin:.8e},{pmax:.8e}"
        );
        let _ = writeln!(
            rep_txt,
            "[{out_name}] pooled={pm:.6e} +/- {ps:.4e} | seed_mean=[{m0:.6e}, {m2:.6e}] | 2s_lo=[{l20:.6e}, {l22:.6e}] | 2s_hi=[{h20:.6e}, {h22:.6e}]"
        );
    }
    fs::write(out_dir.join("multiseed_stability.csv"), stab)
        .map_err(|e| format!("write multiseed_stability.csv: {e}"))?;

    // 2. multiseed_crossings.csv
    let mut xcsv = String::from(
        "seed,seed_hex,n_replicas,solidus_crossings,crossing_rate,cp_lower_95,cp_upper_95,min_melt_margin_k,max_t_fuel_peak_k,one_sided_lower_melt_margin_k\n",
    );
    let mut total_rep = 0_usize;
    let mut total_cross = 0_usize;
    let mut pooled_min_mm = f64::INFINITY;
    let mut pooled_max_tf = f64::NEG_INFINITY;
    for s in &seeds {
        let nr = s.melt_margins.len();
        let cx = s.melt_margins.iter().filter(|&&m| m < 0.0).count();
        let rate = if nr > 0 {
            usize_to_f64(cx) / usize_to_f64(nr)
        } else {
            f64::NAN
        };
        let (c_lo, c_hi) = clopper_pearson_ci(cx, nr, ALPHA);
        let min_mm = s.melt_margins.iter().copied().fold(f64::INFINITY, f64::min);
        let max_tf = s
            .t_fuel_peaks
            .iter()
            .copied()
            .fold(f64::NEG_INFINITY, f64::max);
        let lo1_mm = s
            .summary
            .get("melt_margin_k")
            .map_or(f64::NAN, |r| r.lower_95_95);
        total_rep += nr;
        total_cross += cx;
        pooled_min_mm = pooled_min_mm.min(min_mm);
        pooled_max_tf = pooled_max_tf.max(max_tf);
        let _ = writeln!(
            xcsv,
            "{},0x{:08X},{nr},{cx},{rate:.6},{c_lo:.6},{c_hi:.6},{min_mm:.3},{max_tf:.3},{lo1_mm:.3}",
            s.seed, s.seed
        );
    }
    let p_rate = if total_rep > 0 {
        usize_to_f64(total_cross) / usize_to_f64(total_rep)
    } else {
        f64::NAN
    };
    let (cp_lower, cp_upper) = clopper_pearson_ci(total_cross, total_rep, ALPHA);
    let _ = writeln!(
        xcsv,
        "POOLED,POOLED,{total_rep},{total_cross},{p_rate:.6},{cp_lower:.6},{cp_upper:.6},{pooled_min_mm:.3},{pooled_max_tf:.3},NA"
    );
    fs::write(out_dir.join("multiseed_crossings.csv"), xcsv)
        .map_err(|e| format!("write multiseed_crossings.csv: {e}"))?;
    let _ = writeln!(
        rep_txt,
        "\nSolidus crossings: {total_cross}/{total_rep} ({:.2}%), exact Clopper-Pearson 95% CI [{:.2}%, {:.2}%], min_margin={pooled_min_mm:.2} K, max_T_fuel={pooled_max_tf:.2} K\n",
        100.0 * p_rate,
        100.0 * cp_lower,
        100.0 * cp_upper
    );

    // 3. multiseed_spearman_stability.csv
    let mut sp_csv = String::from(
        "output,input,n_seeds,mean_r_s,mean_abs_r_s,min_r_s,max_r_s,bh_pass_seeds,bonf_pass_seeds,top5_jaccard,top10_jaccard\n",
    );
    for &out_name in &OUTPUTS {
        let per_seed_sp: Vec<(usize, &BTreeMap<String, f64>)> = seeds
            .iter()
            .filter_map(|s| s.summary.get(out_name).map(|r| (r.n_replicas, &r.spearman)))
            .collect();
        if per_seed_sp.is_empty() {
            continue;
        }
        let mut all_inputs: BTreeSet<String> = BTreeSet::new();
        for (_, m) in &per_seed_sp {
            all_inputs.extend(m.keys().cloned());
        }
        if all_inputs.is_empty() {
            continue;
        }
        let input_list: Vec<String> = all_inputs.into_iter().collect();
        let n_inputs = input_list.len();
        let bonf_alpha = ALPHA / usize_to_f64(n_inputs.max(1));
        let mut bh_counts = vec![0_usize; n_inputs];
        let mut bonf_counts = vec![0_usize; n_inputs];
        for &(nr, m) in &per_seed_sp {
            let p_vals: Vec<f64> = input_list
                .iter()
                .map(|inp| m.get(inp).map_or(1.0, |&r| spearman_two_sided_p(r, nr)))
                .collect();
            let bh = benjamini_hochberg_mask(&p_vals, ALPHA);
            for (i, &p) in p_vals.iter().enumerate() {
                if bh[i] {
                    bh_counts[i] += 1;
                }
                if p <= bonf_alpha {
                    bonf_counts[i] += 1;
                }
            }
        }
        let maps_only: Vec<BTreeMap<String, f64>> =
            per_seed_sp.iter().map(|(_, m)| (*m).clone()).collect();
        let j5 = mean_top_k_jaccard(&maps_only, 5);
        let j10 = mean_top_k_jaccard(&maps_only, 10);
        let mut rows_out = Vec::with_capacity(n_inputs);
        for (i, inp) in input_list.iter().enumerate() {
            let rs: Vec<f64> = per_seed_sp
                .iter()
                .filter_map(|(_, m)| m.get(inp).copied())
                .collect();
            if rs.is_empty() {
                continue;
            }
            let nf = usize_to_f64(rs.len());
            let mr = rs.iter().sum::<f64>() / nf;
            let mar = rs.iter().map(|v| v.abs()).sum::<f64>() / nf;
            let mn = rs.iter().copied().fold(f64::INFINITY, f64::min);
            let mx = rs.iter().copied().fold(f64::NEG_INFINITY, f64::max);
            rows_out.push((mar, inp, rs.len(), mr, mn, mx, bh_counts[i], bonf_counts[i]));
        }
        rows_out.sort_by(|a, b| b.0.total_cmp(&a.0));
        for (mar, inp, ns, mr, mn, mx, bh_c, bo_c) in rows_out {
            let _ = writeln!(
                sp_csv,
                "{out_name},{inp},{ns},{mr:.6},{mar:.6},{mn:.6},{mx:.6},{bh_c},{bo_c},{j5:.4},{j10:.4}"
            );
        }
        let _ = writeln!(
            rep_txt,
            "Spearman [{out_name}] top-5 Jaccard={j5:.3} | top-10 Jaccard={j10:.3}"
        );
    }
    fs::write(out_dir.join("multiseed_spearman_stability.csv"), sp_csv)
        .map_err(|e| format!("write multiseed_spearman_stability.csv: {e}"))?;
    fs::write(out_dir.join("multiseed_report.txt"), rep_txt)
        .map_err(|e| format!("write multiseed_report.txt: {e}"))?;

    Ok(MultiseedSummary {
        n_seeds,
        total_replicas: total_rep,
        total_crossings: total_cross,
        cp_lower,
        cp_upper,
    })
}

// - cli dispatch section                                                             - //
/// CLI entry point for `atome-cli bepu-multiseed-report <parent_dir> [--out <dir>]`.
pub(crate) fn dispatch_multiseed_report(args: &[String]) -> ExitCode {
    let Some(parent) = args.get(2) else {
        eprintln!("{MULTISEED_USAGE}");
        return ExitCode::from(2);
    };
    let parent_dir = PathBuf::from(parent);
    let mut out_dir = parent_dir.clone();
    let mut i = 3_usize;
    while i < args.len() {
        match args[i].as_str() {
            "--out" => {
                let Some(v) = args.get(i + 1) else {
                    eprintln!("--out requires a value\n{MULTISEED_USAGE}");
                    return ExitCode::from(2);
                };
                out_dir = PathBuf::from(v);
                i += 2;
            }
            other => {
                eprintln!("unknown option '{other}'\n{MULTISEED_USAGE}");
                return ExitCode::from(2);
            }
        }
    }
    match run_multiseed_report(&parent_dir, &out_dir) {
        Ok(s) => {
            println!(
                "bepu-multiseed-report OK: {} seeds, {} total replicas, crossings={}/{} (CP95 [{:.4}, {:.4}]) -> {}",
                s.n_seeds,
                s.total_replicas,
                s.total_crossings,
                s.total_replicas,
                s.cp_lower,
                s.cp_upper,
                out_dir.display()
            );
            ExitCode::SUCCESS
        }
        Err(e) => {
            eprintln!("bepu-multiseed-report error: {e}");
            ExitCode::from(1)
        }
    }
}

// ------------------------------------------------------------------------------------ //
// - tests section                                                                    - //
// ------------------------------------------------------------------------------------ //
#[cfg(test)]
mod tests {
    use super::*;
    use crate::bepu::steady::parse_seed_u64;

    #[test]
    fn parse_seed_accepts_decimal_and_hex_with_underscores() {
        assert_eq!(parse_seed_u64("1592592402").unwrap(), 0x5EED_0812);
        assert_eq!(parse_seed_u64("0x5EED_0812").unwrap(), 0x5EED_0812);
        assert_eq!(parse_seed_u64("0X5eed0812").unwrap(), 0x5EED_0812);
        assert_eq!(parse_seed_u64("42").unwrap(), 42);
        assert!(parse_seed_u64("").is_err());
        assert!(parse_seed_u64("0xZZ").is_err());
    }

    #[test]
    fn multiseed_report_aggregates_wilks_crossings_and_fdr() {
        let dir = std::env::temp_dir()
            .join(format!("atome_multiseed_test_{}", std::process::id()));
        let _ = fs::remove_dir_all(&dir);
        let seeds = [
            (100_u64, -10.0_f64, 0.70_f64, 0.10_f64),
            (101_u64, 15.0_f64, 0.65_f64, 0.15_f64),
            (102_u64, -5.0_f64, 0.75_f64, 0.05_f64),
        ];
        for (sd, min_mm, r_k, r_noise) in seeds {
            let sd_dir = dir.join(format!("seed_{sd}"));
            fs::create_dir_all(&sd_dir).unwrap();
            let sum_csv = format!(
                "output,n_replicas,seed,mean,std,wilks_order,lower_95_95,upper_95_95,two_sided_wilks_order,two_sided_lower_95_95,two_sided_upper_95_95,spearman_k_fuel,spearman_noise\n\
k_hot,93,{sd},1.024,0.008,2,1.007,1.042,1,1.005,1.043,{r_k},{r_noise}\n\
melt_margin_k,93,{sd},240.0,85.0,2,18.0,390.0,1,{min_mm},400.0,{r_k},{r_noise}\n"
            );
            fs::write(sd_dir.join("summary.csv"), sum_csv).unwrap();
            let mut rep_csv =
                String::from("replica,seed,k_hot,t_fuel_peak_k,melt_margin_k\n");
            for r in 0..93_usize {
                let mm = if r == 0 { min_mm } else { 200.0 };
                let tf = 3023.35 - mm;
                let _ = writeln!(rep_csv, "{r},{sd},1.024,{tf},{mm}");
            }
            fs::write(sd_dir.join("replicas.csv"), rep_csv).unwrap();
        }
        let s = run_multiseed_report(&dir, &dir).expect("multiseed report ok");
        assert_eq!(s.n_seeds, 3);
        assert_eq!(s.total_replicas, 279);
        assert_eq!(s.total_crossings, 2);
        assert!(s.cp_lower > 0.0 && s.cp_upper < 0.03);
        let sp =
            fs::read_to_string(dir.join("multiseed_spearman_stability.csv")).unwrap();
        assert!(sp.contains("k_hot,k_fuel,3,"));
        assert!(sp.contains(",3,3,"));
        let cx = fs::read_to_string(dir.join("multiseed_crossings.csv")).unwrap();
        assert!(cx.contains("POOLED,POOLED,279,2,"));
        let _ = fs::remove_dir_all(&dir);
    }
}
