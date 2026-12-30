// SPDX-License-Identifier: MIT

//! Track E stars, compact objects, and transients study model consuming
//! `atome-astro`.
//!
//! Runs all 5 quantitative external oracles from `atome_astro::oracles::stars`:
//! Read et al. (2009) piecewise-polytropic TOV (`SLy4`, `AP4`, `MPA1`, `H4`),
//! NICER Bogdanov (2019) / Beloborodov (2002) self-lensed pulsar waveform,
//! Neckel & Labs (1994) 5-wavelength solar limb darkening via 1D LTE RT,
//! Nomoto et al. (1984) Type Ia `W7` light curve & `Si II 6355 Å`, and
//! CRAM-16 `56Ni -> 56Co -> 56Fe` + r-process vs. exact Bateman solutions.

#![forbid(unsafe_code)]

use std::fmt::Write as _;
use std::fs;
use std::path::{Path, PathBuf};

use atome_astro::oracles::stars::{StarsOraclesReport, run_stars_oracles};
use atome_study_cli::{StudyError, StudyResult};
use serde::Deserialize;

// - constants section                                                                - //

/// Default relative location of the canonical Track E configuration file.
pub const DEFAULT_CONFIG_REL: &str = "../config/stars.json";

// - types section                                                                    - //

/// Canonical parameter set loaded from `config/stars.json`.
#[derive(Debug, Clone, Deserialize)]
pub struct StarsStudyConfig {
    /// Study identifier recorded in reports and manifests.
    pub study_id: String,
    /// Nuclear-matter EOS identifiers evaluated in TOV oracle.
    pub eos_list: Vec<String>,
    /// Canonical millisecond-pulsar spin frequency (`Hz`).
    pub pulsar_spin_hz: f64,
    /// Deterministic supernova MC seed.
    pub sn_seed: u64,
    /// Reference epochs (`days`) for CRAM-16 vs. Bateman verification.
    pub cram_days: Vec<f64>,
}

/// Concise verification summary returned by [`run_stars_verification`].
#[derive(Debug, Clone)]
pub struct StarsStudySummary {
    /// Study identifier from configuration.
    pub study_id: String,
    /// `SLy4` maximum gravitational mass (`M_sun`).
    pub sly4_m_max: f64,
    /// `SLy4` canonical `1.4 M_sun` radius (`km`).
    pub sly4_r_14_km: f64,
    /// NICER waveform max relative error vs. Beloborodov (2002).
    pub nicer_wf_max_pct: f64,
    /// Maximum 5-band Neckel & Labs (1994) RMS residual.
    pub neckel_max_rms: f64,
    /// Type Ia `W7` bolometric peak epoch (`days`).
    pub sn_t_peak_days: f64,
    /// CRAM-16 8-species r-process max relative error.
    pub cram_rp_rel: f64,
    /// Full oracle report payload.
    pub report: StarsOraclesReport,
}

// - functions section                                                                - //

/// Returns the default path to `stars.json` relative to the crate root.
///
/// # Examples
///
/// ```
/// let p = stars_model::default_config_path();
/// assert_eq!(p.file_name().and_then(|s| s.to_str()), Some("stars.json"));
/// assert!(p.exists());
/// ```
#[must_use]
pub fn default_config_path() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join(DEFAULT_CONFIG_REL)
}

/// Loads and parses a [`StarsStudyConfig`] JSON file from `path`.
///
/// # Errors
///
/// Returns an error if reading or deserializing the configuration file fails.
pub fn load_config(path: &Path) -> StudyResult<StarsStudyConfig> {
    let raw = fs::read_to_string(path)
        .map_err(|e| StudyError::io(format!("read '{}'", path.display()), e))?;
    serde_json::from_str(&raw)
        .map_err(|e| StudyError::Runtime(format!("parse '{}': {e}", path.display())))
}

/// Executes all 5 Track E quantitative external oracles and asserts pass gates.
///
/// # Errors
///
/// Returns an error if any oracle errors or misses its pre-registered gate.
pub fn run_stars_verification(cfg: &StarsStudyConfig) -> StudyResult<StarsStudySummary> {
    let report = run_stars_oracles()
        .map_err(|e| StudyError::Runtime(format!("stars oracles: {e}")))?;
    if !report.passed {
        return Err(StudyError::GateFailed(format!(
            "Track E oracles failed: tov={} nicer={} limb={} sn={} cram={}",
            report.tov_ok, report.nicer_ok, report.limb_ok, report.sn_ok, report.cram_ok
        )));
    }
    let (sly4_m_max, sly4_r_14_km) = report
        .tov
        .first()
        .map_or((0.0, 0.0), |r| (r.m_max_msun, r.r_14_km));
    Ok(StarsStudySummary {
        study_id: cfg.study_id.clone(),
        sly4_m_max,
        sly4_r_14_km,
        nicer_wf_max_pct: report.nicer.beloborodov_max_rel_err * 100.0,
        neckel_max_rms: report.limb.max_rms,
        sn_t_peak_days: report.sn_lc.t_peak_days,
        cram_rp_rel: report.cram_rprocess_max_rel,
        report,
    })
}

/// Writes all 5 Track E oracle CSV files plus `manifest.txt` into `out_dir`.
///
/// # Errors
///
/// Returns an error if creating `out_dir` or writing any CSV file fails.
pub fn emit_stars_oracle_csvs(
    out_dir: &Path,
    summary: &StarsStudySummary,
) -> StudyResult<()> {
    fs::create_dir_all(out_dir)
        .map_err(|e| StudyError::io(format!("mkdir '{}'", out_dir.display()), e))?;
    let rep = &summary.report;

    let mut tov_csv = String::from(
        "eos,m_max_msun,ref_m_max_msun,m_max_rel_err,r_14_km,\
         ref_r_14_km,r_14_rel_err,passed\n",
    );
    for r in &rep.tov {
        let _ = writeln!(
            tov_csv,
            "{},{:.5},{:.3},{:.6},{:.4},{:.3},{:.6},{}",
            r.eos,
            r.m_max_msun,
            r.ref_m_max_msun,
            r.m_max_rel_err,
            r.r_14_km,
            r.ref_r_14_km,
            r.r_14_rel_err,
            r.passed
        );
    }
    fs::write(out_dir.join("oracle_tov_eos.csv"), tov_csv)
        .map_err(|e| StudyError::io("write oracle_tov_eos.csv", e))?;

    let mut nic_csv = String::from("bin,phase,flux,rvm_evpa_rad\n");
    for (i, (&fl, &ev)) in rep
        .nicer
        .pulse_flux
        .iter()
        .zip(&rep.nicer.rvm_evpa_rad)
        .enumerate()
    {
        let ph = u32::try_from(i).map_or(0.0, f64::from) / 64.0;
        let _ = writeln!(nic_csv, "{i},{ph:.6},{fl:.6e},{ev:.6}");
    }
    fs::write(out_dir.join("oracle_nicer_pulse.csv"), nic_csv)
        .map_err(|e| StudyError::io("write oracle_nicer_pulse.csv", e))?;

    let limb_csv = format!(
        "lambda_nm,rms\n373.7,{:.6}\n450.0,{:.6}\n550.0,{:.6}\n\
         650.0,{:.6}\n850.0,{:.6}\n",
        rep.limb.rms_374nm,
        rep.limb.rms_450nm,
        rep.limb.rms_550nm,
        rep.limb.rms_650nm,
        rep.limb.rms_850nm,
    );
    fs::write(out_dir.join("oracle_neckel_labs.csv"), limb_csv)
        .map_err(|e| StudyError::io("write oracle_neckel_labs.csv", e))?;

    let mut sn_csv = String::from("day,l_bol_erg_s,b_flux,v_flux,r_flux\n");
    for p in &rep.sn_lc.points {
        let _ = writeln!(
            sn_csv,
            "{:.3},{:.6e},{:.6e},{:.6e},{:.6e}",
            p.day, p.l_bol_erg_s, p.b_flux, p.v_flux, p.r_flux
        );
    }
    fs::write(out_dir.join("oracle_snia_w7.csv"), sn_csv)
        .map_err(|e| StudyError::io("write oracle_snia_w7.csv", e))?;

    let mut cr_csv =
        String::from("day,max_abs_err,rel_inf_err,max_rel_err,mass_cons_err,passed\n");
    for c in &rep.cram_ni56 {
        let _ = writeln!(
            cr_csv,
            "{:.3},{:.6e},{:.6e},{:.6e},{:.6e},{}",
            c.day, c.max_abs_err, c.rel_inf_err, c.max_rel_err, c.mass_cons_err, c.passed
        );
    }
    fs::write(out_dir.join("oracle_cram16_bateman.csv"), cr_csv)
        .map_err(|e| StudyError::io("write oracle_cram16_bateman.csv", e))?;

    let manifest = format!(
        "study_id={}\ntov_ok={}\nnicer_ok={}\nnicer_wf_max_pct={:.4}\n\
         nicer_wf_rms_pct={:.4}\nnicer_binet_rad={:.3e}\nnicer_vis={:.4}\n\
         limb_ok={}\nlimb_max_rms={:.5}\nsn_ok={}\nsn_t_peak_days={:.2}\n\
         sn_l_peak_erg_s={:.3e}\nsn_arnett_ratio={:.4}\nsn_co_tail={:.4}\n\
         sn_v_siii_km_s={:.1}\ncram_ok={}\ncram_rp_rel={:.3e}\n",
        summary.study_id,
        rep.tov_ok,
        rep.nicer_ok,
        rep.nicer.beloborodov_max_rel_err * 100.0,
        rep.nicer.waveform_rms_rel_err * 100.0,
        rep.nicer.binet_max_rad_err,
        rep.nicer.visible_surface_fraction,
        rep.limb_ok,
        rep.limb.max_rms,
        rep.sn_ok,
        rep.sn_lc.t_peak_days,
        rep.sn_lc.l_peak_erg_s,
        rep.sn_lc.arnett_ratio,
        rep.co56_tail_ratio,
        rep.si_ii_vel_km_s,
        rep.cram_ok,
        rep.cram_rprocess_max_rel,
    );
    fs::write(out_dir.join("manifest.txt"), manifest)
        .map_err(|e| StudyError::io("write manifest.txt", e))?;
    Ok(())
}

// - tests section                                                                    - //

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn track_e_stars_oracles_all_pass() -> StudyResult<()> {
        let cfg = load_config(&default_config_path())?;
        let summary = run_stars_verification(&cfg)?;
        assert!(summary.report.passed);
        assert_eq!(summary.report.tov.len(), 4);
        assert!(summary.nicer_wf_max_pct < 0.5);
        assert!(summary.neckel_max_rms < 0.025);
        assert!(summary.cram_rp_rel < 1.0e-13);
        Ok(())
    }
}
