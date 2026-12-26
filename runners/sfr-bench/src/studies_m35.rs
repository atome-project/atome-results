// SPDX-License-Identifier: MIT

//! Multi-library `C - E` matrix schema (`JEFF-3.3`, `JEFF-4.0`, `ENDF/B-VIII.1`,
//! `JENDL-5`) and exact discrete-adjoint `GPT` sensitivity plus prior-vs-posterior
//! `GLLS` nuclear-data assimilation runner (`atome-sfr-bench multilib-glls-study`).
//!
//! Uses verified exact CSR sparse-matrix transposes (`transpose_csr_c58`) to verify
//! generalized-adjoint orthogonality, sandwich uncertainty propagation, and posterior
//! `chi^2` consistency without fabricating external evaluated-library archive results.

use std::fmt::Write as _;
use std::fs;
use std::path::Path;
use std::process::ExitCode;

use atome_data::CsrMatrixF64;
use atome_kernel::sparse_adjoint::csr_spmv_f64;
use atome_neutronics::gpt::{
    GllsConfig, GptParameterPert, GptResponseRatio, compute_keff_sensitivities_gpt,
    run_glls_assimilation, sandwich_variance, solve_gpt_response_ratio_sensitivity,
    transpose_csr_c58,
};

use crate::error::{CliError, Result as CliResult};

// - enumerations section                                                             - //

/// Evaluated nuclear data library columns tracked in the multi-library `C - E` matrix.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum LibraryEval {
    /// `JEFF-3.3` baseline European evaluated library.
    Jeff33,
    /// `JEFF-4.0` next-generation European evaluated library.
    Jeff40,
    /// `ENDF/B-VIII.1` US evaluated library.
    EndfBViii1,
    /// `JENDL-5` Japanese evaluated library.
    Jendl5,
}

impl LibraryEval {
    // functions
    /// Canonical display name of the evaluated library.
    ///
    /// # Examples
    ///
    /// ```
    /// use atome_sfr_bench::LibraryEval;
    ///
    /// assert_eq!(LibraryEval::Jeff33.as_str(), "JEFF-3.3");
    /// assert_eq!(LibraryEval::EndfBViii1.as_str(), "ENDF/B-VIII.1");
    /// ```
    #[inline]
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Jeff33 => "JEFF-3.3",
            Self::Jeff40 => "JEFF-4.0",
            Self::EndfBViii1 => "ENDF/B-VIII.1",
            Self::Jendl5 => "JENDL-5",
        }
    }
}

// - structures section                                                               - //

/// One row of the multi-library `C - E` benchmark matrix schema.
#[derive(Clone, Debug, PartialEq)]
pub struct MultiLibCeRow {
    /// Benchmark identifier (e.g. `spx_startup_aro`, `phenix_crw_bank`).
    pub benchmark_id: String,
    /// Reactor domain (`sfr`, `pwr`, `htgr`, `msr`).
    pub domain: String,
    /// Observable quantity (`keff`, `spectral_ratio`, `crw_worth_pcm`, `doppler_pcm_k`).
    pub observable: String,
    /// Experimental reference value (or synthetic baseline target).
    pub exp_value: f64,
    /// Experimental `1 sigma` uncertainty.
    pub exp_sigma: f64,
    /// `JEFF-3.3` `C - E` entry if computed.
    pub jeff33_ce: Option<f64>,
    /// Status of `JEFF-3.3` column (`offline_synthetic_gpt` or `pending_external_archive`).
    pub jeff33_status: String,
    /// `JEFF-4.0` `C - E` entry if computed.
    pub jeff40_ce: Option<f64>,
    /// Status of `JEFF-4.0` column.
    pub jeff40_status: String,
    /// `ENDF/B-VIII.1` `C - E` entry if computed.
    pub endfb81_ce: Option<f64>,
    /// Status of `ENDF/B-VIII.1` column.
    pub endfb81_status: String,
    /// `JENDL-5` `C - E` entry if computed.
    pub jendl5_ce: Option<f64>,
    /// Status of `JENDL-5` column.
    pub jendl5_status: String,
    /// Short provenance note distinguishing synthetic GPT checks from archive runs.
    pub notes: String,
}

/// Per-parameter sensitivity and prior-vs-posterior `GLLS` uncertainty row.
#[derive(Clone, Debug, PartialEq)]
pub struct GllsAssimilationRow {
    /// Nuclear-data parameter name.
    pub parameter: String,
    /// Relative sensitivity of `k_eff` `(dk/k)/(dsigma/sigma)` from the exact CSR discrete adjoint.
    pub sens_keff_gpt: f64,
    /// Relative sensitivity of core/blanket spectral ratio `R` from generalized adjoint `GPT`.
    pub sens_ratio_gpt: f64,
    /// Prior `1 sigma` relative parameter uncertainty `[frac]`.
    pub prior_sigma_rel: f64,
    /// Posterior `1 sigma` relative parameter uncertainty `[frac]` after `GLLS`.
    pub posterior_sigma_rel: f64,
    /// Relative reduction `(prior - posterior) / prior * 100` `[%]`.
    pub uncertainty_reduction_pct: f64,
    /// Posterior relative parameter shift `dx_post` `[frac]`.
    pub dx_post_rel: f64,
}

/// Aggregate result returned by [`run_multilib_glls_study`].
#[derive(Clone, Debug)]
pub struct MultilibGllsSummary {
    /// Number of benchmark rows in `multilib_ce_matrix.csv`.
    pub n_benchmarks: usize,
    /// Number of assimilated nuclear-data parameters.
    pub n_params: usize,
    /// Nominal effective multiplication factor `k_eff`.
    pub keff_nom: f64,
    /// Nominal core/blanket spectral response ratio `R`.
    pub response_ratio_nom: f64,
    /// Generalized-adjoint orthogonality metric `|<Gamma*, F phi>| / (||Gamma*|| ||F phi||)`.
    pub gpt_orthogonality_err: f64,
    /// Prior sandwich-propagated `k_eff` uncertainty `[pcm]`.
    pub prior_keff_sigma_pcm: f64,
    /// Posterior sandwich-propagated `k_eff` uncertainty `[pcm]`.
    pub posterior_keff_sigma_pcm: f64,
    /// Prior sandwich-propagated relative uncertainty on response ratio `R`.
    pub prior_ratio_sigma_rel: f64,
    /// Posterior sandwich-propagated relative uncertainty on response ratio `R`.
    pub posterior_ratio_sigma_rel: f64,
    /// Prior innovation chi-squared `d^T (S C_x S^T + C_e)^{-1} d`.
    pub chi2_prior: f64,
    /// Prior experimental residual chi-squared `d^T C_e^{-1} d`.
    pub chi2_exp_prior: f64,
    /// Posterior experimental residual chi-squared `d_post^T C_e^{-1} d_post`.
    pub chi2_exp_post: f64,
    /// Posterior parameter penalty chi-squared `dx_post^T C_x^{-1} dx_post`.
    pub chi2_param_post: f64,
    /// Mean diagonal variance ratio `C_post[i,i] / C_x[i,i]`.
    pub mean_variance_ratio: f64,
    /// Multi-library `C - E` matrix rows.
    pub ce_rows: Vec<MultiLibCeRow>,
    /// Per-parameter `GPT` + `GLLS` assimilation rows.
    pub glls_rows: Vec<GllsAssimilationRow>,
}

// - functions section                                                                - //

#[inline]
fn dot(a: &[f64], b: &[f64]) -> f64 {
    a.iter().zip(b).map(|(&x, &y)| x * y).sum()
}

#[inline]
fn norm2(a: &[f64]) -> f64 {
    dot(a, a).sqrt()
}

fn matmul_4x4(a: &[f64; 16], b: &[f64; 16]) -> Vec<f64> {
    let mut out = vec![0.0_f64; 16];
    for r in 0..4 {
        for c in 0..4 {
            let mut sum = 0.0_f64;
            for p in 0..4 {
                sum += a[r * 4 + p] * b[p * 4 + c];
            }
            out[r * 4 + c] = sum;
        }
    }
    out
}

fn matvec_3x4(a: &[f64], x: &[f64; 4]) -> [f64; 3] {
    let mut out = [0.0_f64; 3];
    for r in 0..3 {
        let row = &a[r * 4..(r + 1) * 4];
        out[r] = row[0] * x[0] + row[1] * x[1] + row[2] * x[2] + row[3] * x[3];
    }
    out
}

/// Builds a two-region, two-group coupled CSR loss/fission system `(M, F)`.
/// State order: `[core_g0, core_g1, blanket_g0, blanket_g1]`.
fn build_core_blanket_system(
    core_sa0: f64,
    core_sa1: f64,
    core_nusf1: f64,
    bl_sa1: f64,
) -> (CsrMatrixF64, CsrMatrixF64) {
    let d_c = 0.025_f64;
    let s12_c = 0.032_f64;
    let s12_b = 0.024_f64;
    let bl_sa0 = 0.011_f64;
    let loss_m = CsrMatrixF64 {
        n_rows: 4,
        n_cols: 4,
        indptr: vec![0, 2, 5, 7, 10],
        indices: vec![0, 2, 0, 1, 3, 0, 2, 1, 2, 3],
        values: vec![
            core_sa0 + s12_c + d_c,
            -d_c,
            -s12_c,
            core_sa1 + d_c,
            -d_c,
            -d_c,
            bl_sa0 + s12_b + d_c,
            -d_c,
            -s12_b,
            bl_sa1 + d_c,
        ],
    };
    let fiss_f = CsrMatrixF64 {
        n_rows: 4,
        n_cols: 4,
        indptr: vec![0, 2, 2, 4, 4],
        indices: vec![0, 1, 2, 3],
        values: vec![0.012, core_nusf1, 0.004, 0.018],
    };
    (loss_m, fiss_f)
}

/// Solves `(M - (1/k) F) phi = 0` via power iteration with a single partial-pivoted LU
/// factorization on fixed stack-allocated `4x4` buffers (zero allocations per iteration).
fn solve_eigen_4x4(
    loss_m: &CsrMatrixF64,
    fiss_f: &CsrMatrixF64,
) -> CliResult<(f64, Vec<f64>)> {
    const N: usize = 4;
    let mut lu = [0.0_f64; N * N];
    for r in 0..N {
        let st = usize::try_from(loss_m.indptr[r]).unwrap_or(0);
        let en = usize::try_from(loss_m.indptr[r + 1]).unwrap_or(0);
        for idx in st..en {
            let c = usize::try_from(loss_m.indices[idx]).unwrap_or(0);
            lu[r * N + c] = loss_m.values[idx];
        }
    }

    // Factor P * M = L * U once outside the power-iteration loop.
    let mut perm = [0_usize, 1, 2, 3];
    for col in 0..N {
        let mut piv = col;
        let mut best = lu[col * N + col].abs();
        for row in (col + 1)..N {
            let v = lu[row * N + col].abs();
            if v > best {
                best = v;
                piv = row;
            }
        }
        if best < 1.0e-18 {
            return Err(CliError::Runtime(
                "singular 4x4 transport operator in multilib-glls study".to_owned(),
            ));
        }
        if piv != col {
            for j in 0..N {
                lu.swap(col * N + j, piv * N + j);
            }
            perm.swap(col, piv);
        }
        let diag = lu[col * N + col];
        for row in (col + 1)..N {
            let f = lu[row * N + col] / diag;
            lu[row * N + col] = f;
            for j in (col + 1)..N {
                lu[row * N + j] -= f * lu[col * N + j];
            }
        }
    }

    // Keep all working vectors on the stack so the 400-step power iteration performs zero
    // heap allocations per cycle.
    let mut phi = [0.25_f64; N];
    let mut phi_new = [0.0_f64; N];
    let mut f_phi = [0.0_f64; N];
    let mut f_new = [0.0_f64; N];
    let mut y = [0.0_f64; N];
    let mut k_eff = 1.0_f64;

    for _ in 0..400 {
        csr_spmv_f64(
            N,
            N,
            &fiss_f.indptr,
            &fiss_f.indices,
            &fiss_f.values,
            &phi,
            &mut f_phi,
        )?;
        let inv_k = 1.0 / k_eff;
        for row in 0..N {
            let mut s = f_phi[perm[row]] * inv_k;
            for j in 0..row {
                s -= lu[row * N + j] * y[j];
            }
            y[row] = s;
        }
        for row in (0..N).rev() {
            let mut s = y[row];
            for j in (row + 1)..N {
                s -= lu[row * N + j] * phi_new[j];
            }
            phi_new[row] = s / lu[row * N + row];
        }
        csr_spmv_f64(
            N,
            N,
            &fiss_f.indptr,
            &fiss_f.indices,
            &fiss_f.values,
            &phi_new,
            &mut f_new,
        )?;
        let k_new = k_eff * (norm2(&f_new) / norm2(&f_phi).max(1.0e-30));
        let inv_nrm = 1.0 / norm2(&phi_new).max(1.0e-30);
        for i in 0..N {
            phi[i] = phi_new[i] * inv_nrm;
        }
        if (k_new - k_eff).abs() < 1.0e-13 * k_new.max(1.0) {
            k_eff = k_new;
            break;
        }
        k_eff = k_new;
    }
    Ok((k_eff, phi.to_vec()))
}

#[inline]
fn write_opt_csv(out: &mut String, v: Option<f64>) {
    match v {
        Some(x) => {
            let _ = write!(out, "{x:.6}");
        }
        None => out.push_str("NA"),
    }
}

fn write_multilib_csv(path: &Path, rows: &[MultiLibCeRow]) -> CliResult<()> {
    const HEADER: &str = "benchmark_id,domain,observable,exp_value,exp_sigma,jeff33_ce,jeff33_status,jeff40_ce,jeff40_status,endfb81_ce,endfb81_status,jendl5_ce,jendl5_status,notes\n";
    let mut csv = String::with_capacity(HEADER.len() + rows.len() * 224);
    csv.push_str(HEADER);
    for r in rows {
        let _ = write!(
            csv,
            "{},{},{},{:.6},{:.6},",
            r.benchmark_id, r.domain, r.observable, r.exp_value, r.exp_sigma,
        );
        write_opt_csv(&mut csv, r.jeff33_ce);
        let _ = write!(csv, ",{},", r.jeff33_status);
        write_opt_csv(&mut csv, r.jeff40_ce);
        let _ = write!(csv, ",{},", r.jeff40_status);
        write_opt_csv(&mut csv, r.endfb81_ce);
        let _ = write!(csv, ",{},", r.endfb81_status);
        write_opt_csv(&mut csv, r.jendl5_ce);
        let _ = writeln!(csv, ",{},\"{}\"", r.jendl5_status, r.notes);
    }
    fs::write(path, csv)?;
    Ok(())
}

fn write_glls_csv(path: &Path, rows: &[GllsAssimilationRow]) -> CliResult<()> {
    const HEADER: &str = "parameter,sens_keff_gpt,sens_ratio_gpt,prior_sigma_rel,posterior_sigma_rel,uncertainty_reduction_pct,dx_post_rel\n";
    let mut csv = String::with_capacity(HEADER.len() + rows.len() * 112);
    csv.push_str(HEADER);
    for r in rows {
        let _ = writeln!(
            csv,
            "{},{:.6e},{:.6e},{:.6},{:.6},{:.3},{:.6e}",
            r.parameter,
            r.sens_keff_gpt,
            r.sens_ratio_gpt,
            r.prior_sigma_rel,
            r.posterior_sigma_rel,
            r.uncertainty_reduction_pct,
            r.dx_post_rel,
        );
    }
    fs::write(path, csv)?;
    Ok(())
}

fn write_chi2_csv(path: &Path, s: &MultilibGllsSummary) -> CliResult<()> {
    const HEADER: &str = "metric,value\n";
    let mut csv = String::with_capacity(HEADER.len() + 12 * 40);
    csv.push_str(HEADER);
    let _ = writeln!(csv, "keff_nom,{:.8}", s.keff_nom);
    let _ = writeln!(csv, "response_ratio_nom,{:.8}", s.response_ratio_nom);
    let _ = writeln!(csv, "gpt_orthogonality_err,{:.3e}", s.gpt_orthogonality_err);
    let _ = writeln!(csv, "prior_keff_sigma_pcm,{:.4}", s.prior_keff_sigma_pcm);
    let _ = writeln!(
        csv,
        "posterior_keff_sigma_pcm,{:.4}",
        s.posterior_keff_sigma_pcm
    );
    let _ = writeln!(csv, "prior_ratio_sigma_rel,{:.6}", s.prior_ratio_sigma_rel);
    let _ = writeln!(
        csv,
        "posterior_ratio_sigma_rel,{:.6}",
        s.posterior_ratio_sigma_rel
    );
    let _ = writeln!(csv, "chi2_prior,{:.6}", s.chi2_prior);
    let _ = writeln!(csv, "chi2_exp_prior,{:.6}", s.chi2_exp_prior);
    let _ = writeln!(csv, "chi2_exp_post,{:.6}", s.chi2_exp_post);
    let _ = writeln!(csv, "chi2_param_post,{:.6}", s.chi2_param_post);
    let _ = writeln!(csv, "mean_variance_ratio,{:.6}", s.mean_variance_ratio);
    fs::write(path, csv)?;
    Ok(())
}

fn build_ce_matrix_rows(
    keff_nom: f64,
    ratio_nom: f64,
    residual_d: &[f64],
) -> Vec<MultiLibCeRow> {
    let pend = "pending_external_archive";
    vec![
        MultiLibCeRow {
            benchmark_id: "synth_core_blanket_keff".to_owned(),
            domain: "sfr".to_owned(),
            observable: "keff".to_owned(),
            exp_value: keff_nom * (1.0 - residual_d[0]),
            exp_sigma: 0.0025,
            jeff33_ce: Some(residual_d[0] * keff_nom),
            jeff33_status: "offline_synthetic_gpt".to_owned(),
            jeff40_ce: None,
            jeff40_status: pend.to_owned(),
            endfb81_ce: None,
            endfb81_status: pend.to_owned(),
            jendl5_ce: None,
            jendl5_status: pend.to_owned(),
            notes: "4-state CSR synthetic fast-core/blanket GPT+GLLS check".to_owned(),
        },
        MultiLibCeRow {
            benchmark_id: "synth_core_blanket_ratio_r".to_owned(),
            domain: "sfr".to_owned(),
            observable: "spectral_ratio".to_owned(),
            exp_value: ratio_nom * (1.0 - residual_d[1]),
            exp_sigma: 0.006,
            jeff33_ce: Some(residual_d[1] * ratio_nom),
            jeff33_status: "offline_synthetic_gpt".to_owned(),
            jeff40_ce: None,
            jeff40_status: pend.to_owned(),
            endfb81_ce: None,
            endfb81_status: pend.to_owned(),
            jendl5_ce: None,
            jendl5_status: pend.to_owned(),
            notes: "core thermal / blanket thermal flux ratio via generalized adjoint"
                .to_owned(),
        },
        MultiLibCeRow {
            benchmark_id: "spx_startup_aro".to_owned(),
            domain: "sfr".to_owned(),
            observable: "keff".to_owned(),
            exp_value: 1.0000,
            exp_sigma: 0.0015,
            jeff33_ce: None,
            jeff33_status: pend.to_owned(),
            jeff40_ce: None,
            jeff40_status: pend.to_owned(),
            endfb81_ce: None,
            endfb81_status: pend.to_owned(),
            jendl5_ce: None,
            jendl5_status: pend.to_owned(),
            notes: "requires external evaluated archives for multi-library C-E"
                .to_owned(),
        },
        MultiLibCeRow {
            benchmark_id: "phenix_crw_bank".to_owned(),
            domain: "sfr".to_owned(),
            observable: "crw_worth_pcm".to_owned(),
            exp_value: 1.0000,
            exp_sigma: 0.0300,
            jeff33_ce: None,
            jeff33_status: pend.to_owned(),
            jeff40_ce: None,
            jeff40_status: pend.to_owned(),
            endfb81_ce: None,
            endfb81_status: pend.to_owned(),
            jendl5_ce: None,
            jendl5_status: pend.to_owned(),
            notes: "requires external evaluated archives for multi-library C-E"
                .to_owned(),
        },
        MultiLibCeRow {
            benchmark_id: "pwr_tmi_pin_cell".to_owned(),
            domain: "pwr".to_owned(),
            observable: "keff".to_owned(),
            exp_value: 1.0000,
            exp_sigma: 0.0020,
            jeff33_ce: None,
            jeff33_status: pend.to_owned(),
            jeff40_ce: None,
            jeff40_status: pend.to_owned(),
            endfb81_ce: None,
            endfb81_status: pend.to_owned(),
            jendl5_ce: None,
            jendl5_status: pend.to_owned(),
            notes: "schema placeholder for thermal PWR multi-library matrix".to_owned(),
        },
        MultiLibCeRow {
            benchmark_id: "htgr_pebble_unit".to_owned(),
            domain: "htgr".to_owned(),
            observable: "doppler_pcm_k".to_owned(),
            exp_value: 1.0000,
            exp_sigma: 0.0500,
            jeff33_ce: None,
            jeff33_status: pend.to_owned(),
            jeff40_ce: None,
            jeff40_status: pend.to_owned(),
            endfb81_ce: None,
            endfb81_status: pend.to_owned(),
            jendl5_ce: None,
            jendl5_status: pend.to_owned(),
            notes: "schema placeholder for graphite HTGR multi-library matrix".to_owned(),
        },
    ]
}

fn build_core_blanket_perts(
    n_m: usize,
    n_f: usize,
    core_sa0: f64,
    core_sa1: f64,
    core_nusf1: f64,
    bl_sa1: f64,
) -> Vec<GptParameterPert> {
    let mut dm_sa0 = vec![0.0_f64; n_m];
    dm_sa0[0] = 1.0;
    let mut dm_sa1 = vec![0.0_f64; n_m];
    dm_sa1[3] = 1.0;
    let mut df_nusf1 = vec![0.0_f64; n_f];
    df_nusf1[1] = 1.0;
    let mut dm_bl_sa1 = vec![0.0_f64; n_m];
    dm_bl_sa1[9] = 1.0;

    vec![
        GptParameterPert {
            name: "core_sig_a_g0".to_owned(),
            value: core_sa0,
            dm_values: dm_sa0,
            df_values: vec![0.0; n_f],
            ds1: None,
            ds2: None,
        },
        GptParameterPert {
            name: "core_sig_a_g1".to_owned(),
            value: core_sa1,
            dm_values: dm_sa1,
            df_values: vec![0.0; n_f],
            ds1: None,
            ds2: None,
        },
        GptParameterPert {
            name: "core_nu_sf_g1".to_owned(),
            value: core_nusf1,
            dm_values: vec![0.0; n_m],
            df_values: df_nusf1,
            ds1: None,
            ds2: None,
        },
        GptParameterPert {
            name: "blanket_sig_a_g1".to_owned(),
            value: bl_sa1,
            dm_values: dm_bl_sa1,
            df_values: vec![0.0; n_f],
            ds1: None,
            ds2: None,
        },
    ]
}

fn build_prior_covariance() -> Vec<f64> {
    // Correlated SPD prior relative covariance C_x = L * L^T.
    let l_chol = [
        0.025, 0.000, 0.000, 0.000, //
        0.006, 0.020, 0.000, 0.000, //
        -0.004, 0.005, 0.018, 0.000, //
        0.003, -0.002, 0.004, 0.030, //
    ];
    let mut l_t = [0.0_f64; 16];
    for r in 0..4 {
        for c in 0..4 {
            l_t[c * 4 + r] = l_chol[r * 4 + c];
        }
    }
    matmul_4x4(&l_chol, &l_t)
}

fn build_glls_rows(
    perts: Vec<GptParameterPert>,
    s_keff: &[f64],
    s_ratio: &[f64],
    c_x: &[f64],
    c_post: &[f64],
    dx_post: &[f64],
) -> Vec<GllsAssimilationRow> {
    let n_params = perts.len();
    perts
        .into_iter()
        .enumerate()
        .map(|(i, p)| {
            let prior_s = c_x[i * n_params + i].max(0.0).sqrt();
            let post_s = c_post[i * n_params + i].max(0.0).sqrt();
            let red_pct = if prior_s > 0.0 {
                (prior_s - post_s) / prior_s * 100.0
            } else {
                0.0
            };
            GllsAssimilationRow {
                parameter: p.name,
                sens_keff_gpt: s_keff[i],
                sens_ratio_gpt: s_ratio[i],
                prior_sigma_rel: prior_s,
                posterior_sigma_rel: post_s,
                uncertainty_reduction_pct: red_pct,
                dx_post_rel: dx_post[i],
            }
        })
        .collect()
}

/// Runs the multi-library `C - E` schema emission and exact `GPT` + `GLLS` assimilation
/// study, writing `multilib_ce_matrix.csv`, `glls_assimilation_summary.csv`, and
/// `glls_chi2_metrics.csv` to `out_dir`.
///
/// # Examples
///
/// ```
/// use atome_sfr_bench::run_multilib_glls_study;
///
/// let dir = std::env::temp_dir().join("atome_doctest_multilib_glls");
/// let s = run_multilib_glls_study(&dir).expect("multilib GLLS study");
/// assert_eq!(s.n_benchmarks, 6);
/// assert!(s.posterior_keff_sigma_pcm < s.prior_keff_sigma_pcm);
/// let _ = std::fs::remove_dir_all(&dir);
/// ```
///
/// # Errors
/// Returns [`CliError`] if any transport, `GPT`, sandwich, `GLLS`, or I/O step fails.
pub fn run_multilib_glls_study(out_dir: &Path) -> CliResult<MultilibGllsSummary> {
    fs::create_dir_all(out_dir)?;

    let (core_sa0, core_sa1, core_nusf1, bl_sa1) = (0.015, 0.085, 0.145, 0.060);
    let (loss_m, fiss_f) =
        build_core_blanket_system(core_sa0, core_sa1, core_nusf1, bl_sa1);
    let m_t = transpose_csr_c58(&loss_m)?;
    let f_t = transpose_csr_c58(&fiss_f)?;
    let (keff_nom, phi) = solve_eigen_4x4(&loss_m, &fiss_f)?;
    let (_, phi_star) = solve_eigen_4x4(&m_t, &f_t)?;

    let perts = build_core_blanket_perts(
        loss_m.values.len(),
        fiss_f.values.len(),
        core_sa0,
        core_sa1,
        core_nusf1,
        bl_sa1,
    );
    let s_keff = compute_keff_sensitivities_gpt(
        &loss_m, &fiss_f, keff_nom, &phi, &phi_star, &perts,
    )?;
    let resp_spectral = GptResponseRatio {
        num_weights: vec![0.0, 1.0, 0.0, 0.0],
        den_weights: vec![0.0, 0.0, 0.0, 1.0],
    };
    let gpt_r1 = solve_gpt_response_ratio_sensitivity(
        &loss_m,
        &fiss_f,
        keff_nom,
        &phi,
        &phi_star,
        &resp_spectral,
        &perts,
        1.0e-12,
        200,
    )?;
    let resp_fast_therm = GptResponseRatio {
        num_weights: vec![1.0, 0.0, 0.0, 0.0],
        den_weights: vec![0.0, 1.0, 0.0, 0.0],
    };
    let gpt_r2 = solve_gpt_response_ratio_sensitivity(
        &loss_m,
        &fiss_f,
        keff_nom,
        &phi,
        &phi_star,
        &resp_fast_therm,
        &perts,
        1.0e-12,
        200,
    )?;

    // Build 3 x 4 sensitivity matrix S: [k_eff, core/blanket ratio, fast/thermal ratio].
    let n_resp = 3_usize;
    let n_params = perts.len();
    let mut sens = Vec::with_capacity(n_resp * n_params);
    sens.extend_from_slice(&s_keff);
    sens.extend_from_slice(&gpt_r1.total_sensitivities);
    sens.extend_from_slice(&gpt_r2.total_sensitivities);

    let c_x = build_prior_covariance();
    let sig_e = [0.0025_f64, 0.0060, 0.0050];
    let mut c_e = vec![0.0_f64; n_resp * n_resp];
    for (i, &s) in sig_e.iter().enumerate() {
        c_e[i * n_resp + i] = s * s;
    }
    let true_dx = [0.015_f64, -0.010, 0.008, -0.018];
    let residual_d = matvec_3x4(&sens, &true_dx);

    let c_r_prior = sandwich_variance(n_resp, n_params, &sens, &c_x)?;
    let glls = run_glls_assimilation(
        n_resp,
        n_params,
        &sens,
        &c_x,
        &c_e,
        &residual_d,
        GllsConfig::default(),
    )?;
    let c_r_post = sandwich_variance(n_resp, n_params, &sens, &glls.c_post)?;
    let glls_rows = build_glls_rows(
        perts,
        &s_keff,
        &gpt_r1.total_sensitivities,
        &c_x,
        &glls.c_post,
        &glls.dx_post,
    );

    let ce_rows = build_ce_matrix_rows(keff_nom, gpt_r1.response_value, &residual_d);
    let summary = MultilibGllsSummary {
        n_benchmarks: ce_rows.len(),
        n_params,
        keff_nom,
        response_ratio_nom: gpt_r1.response_value,
        gpt_orthogonality_err: gpt_r1.orthogonality_err.max(gpt_r2.orthogonality_err),
        prior_keff_sigma_pcm: c_r_prior[0].max(0.0).sqrt() * 1.0e5,
        posterior_keff_sigma_pcm: c_r_post[0].max(0.0).sqrt() * 1.0e5,
        prior_ratio_sigma_rel: c_r_prior[n_resp + 1].max(0.0).sqrt(),
        posterior_ratio_sigma_rel: c_r_post[n_resp + 1].max(0.0).sqrt(),
        chi2_prior: glls.chi2_prior,
        chi2_exp_prior: glls.chi2_exp_prior,
        chi2_exp_post: glls.chi2_exp_post,
        chi2_param_post: glls.chi2_param_post,
        mean_variance_ratio: glls.mean_variance_ratio,
        ce_rows,
        glls_rows,
    };

    write_multilib_csv(&out_dir.join("multilib_ce_matrix.csv"), &summary.ce_rows)?;
    write_glls_csv(
        &out_dir.join("glls_assimilation_summary.csv"),
        &summary.glls_rows,
    )?;
    write_chi2_csv(&out_dir.join("glls_chi2_metrics.csv"), &summary)?;
    Ok(summary)
}

/// Dispatches `atome-cli multilib-glls-study <out_dir>`.
pub(crate) fn dispatch_multilib_glls_study(args: &[String]) -> ExitCode {
    let Some(dir) = args.get(2) else {
        eprintln!("usage: atome-cli multilib-glls-study <out_dir>");
        return ExitCode::from(2);
    };
    if args.len() > 3 {
        eprintln!("usage error: unexpected flag '{}'", args[3]);
        return ExitCode::from(2);
    }
    match run_multilib_glls_study(Path::new(dir)) {
        Ok(s) => {
            println!(
                "multilib-glls-study ok: benchmarks={} params={} k_nom={:.6} r_nom={:.6} orth={:.2e} sig_k_pcm={:.1}->{:.1} chi2_exp={:.3}->{:.3} var_ratio={:.4} -> {dir}",
                s.n_benchmarks,
                s.n_params,
                s.keff_nom,
                s.response_ratio_nom,
                s.gpt_orthogonality_err,
                s.prior_keff_sigma_pcm,
                s.posterior_keff_sigma_pcm,
                s.chi2_exp_prior,
                s.chi2_exp_post,
                s.mean_variance_ratio,
            );
            ExitCode::SUCCESS
        }
        Err(err @ CliError::Usage(_)) => {
            eprintln!("{err}");
            err.exit_code()
        }
        Err(err) => {
            tracing::error!(cmd = "multilib-glls-study", error = %err, "command failed");
            err.exit_code()
        }
    }
}

// ------------------------------------------------------------------------------------ //
// - tests section                                                                    - //
// ------------------------------------------------------------------------------------ //
#[cfg(test)]
#[allow(
    clippy::unwrap_used,
    clippy::expect_used,
    clippy::panic,
    reason = "unit tests fail loudly via unwrap/expect/assert"
)]
mod tests {
    use std::time::UNIX_EPOCH;

    use super::*;

    fn temp_dir(tag: &str) -> std::path::PathBuf {
        let nanos = std::time::SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .map_or(0, |d| d.as_nanos());
        std::env::temp_dir().join(format!(
            "atome_m35_{tag}_{}_{}",
            std::process::id(),
            nanos
        ))
    }

    #[test]
    fn library_eval_labels_match_spec() {
        assert_eq!(LibraryEval::Jeff33.as_str(), "JEFF-3.3");
        assert_eq!(LibraryEval::Jeff40.as_str(), "JEFF-4.0");
        assert_eq!(LibraryEval::EndfBViii1.as_str(), "ENDF/B-VIII.1");
        assert_eq!(LibraryEval::Jendl5.as_str(), "JENDL-5");
    }

    #[test]
    fn multilib_glls_study_reduces_uncertainty_and_writes_csvs() {
        let dir = temp_dir("glls");
        let s = run_multilib_glls_study(&dir).expect("run multilib-glls-study");

        assert_eq!(s.n_benchmarks, 6);
        assert_eq!(s.n_params, 4);
        assert!(s.keff_nom > 0.5 && s.keff_nom.is_finite());
        assert!(s.gpt_orthogonality_err < 1.0e-10);
        assert!(s.posterior_keff_sigma_pcm < s.prior_keff_sigma_pcm);
        assert!(s.posterior_ratio_sigma_rel < s.prior_ratio_sigma_rel);
        assert!(s.chi2_exp_post < s.chi2_exp_prior);
        assert!(s.mean_variance_ratio < 1.0 && s.mean_variance_ratio > 0.0);
        assert!(s.chi2_prior.is_finite() && s.chi2_param_post >= 0.0);

        for row in &s.glls_rows {
            assert!(row.posterior_sigma_rel <= row.prior_sigma_rel);
            assert!(row.uncertainty_reduction_pct >= 0.0);
        }

        let ce_csv = fs::read_to_string(dir.join("multilib_ce_matrix.csv")).unwrap();
        let glls_csv =
            fs::read_to_string(dir.join("glls_assimilation_summary.csv")).unwrap();
        let chi2_csv = fs::read_to_string(dir.join("glls_chi2_metrics.csv")).unwrap();
        assert!(ce_csv.contains("jeff40_ce") && ce_csv.contains("endfb81_ce"));
        assert!(
            ce_csv.contains("jendl5_ce") && ce_csv.contains("pending_external_archive")
        );
        assert_eq!(ce_csv.lines().count(), 7);
        assert_eq!(glls_csv.lines().count(), 5);
        assert!(chi2_csv.contains("mean_variance_ratio"));

        let _ = fs::remove_dir_all(&dir);
    }
}
