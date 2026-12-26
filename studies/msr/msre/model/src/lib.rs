// SPDX-License-Identifier: MIT

//! ORNL `MSRE` graphite-moderated `FLiBe` molten-salt reactor study consuming
//! `atome-sdk` (`msr`).
//!
//! Loads canonical MSRE loop and safety parameters from `core_map/msre_core.json`, builds an
//! axisymmetric [`MsrCoreSpec`] (`RzMesh`) with `SaltComposition::Flibe`, solves steady-state
//! nominal and thermally expanded eigenvalues via [`MsrPipeline`] to verify a negative
//! fuel-salt temperature reactivity coefficient, quantifies circulating-precursor `beta_eff`
//! loss via [`effective_beta_eff`], and checks freezing/boiling/Hastelloy-N vessel margins
//! via [`SaltEos::flibe`] and [`evaluate_msr_safety_margins`].

use std::fs;
use std::path::{Path, PathBuf};
use std::sync::Arc;

use atome_sdk::atome_data::{CsrMatrixF64, Kelvin, MacroXsField, MacroXsState, Pascal};
use atome_sdk::msr::prelude::*;
use serde::Deserialize;

// - constants section                                                                - //

/// Default relative location of the canonical ORNL `MSRE` specification JSON.
pub const DEFAULT_CONFIG_REL: &str = "../core_map/msre_core.json";

// - structures section                                                               - //

/// Safety and validation limits loaded from `msre_core.json`.
#[derive(Clone, Debug, Deserialize, PartialEq)]
pub struct MsreLimitsSpec {
    /// Minimum margin above salt freezing temperature `[K]`.
    pub min_freeze_margin_k: f64,
    /// Minimum margin below salt boiling temperature `[K]`.
    pub min_boiling_margin_k: f64,
    /// Maximum Hastelloy-N vessel temperature `[K]`.
    pub max_vessel_temp_k: f64,
    /// Reactivity acceptance gate `[pcm]`.
    pub reactivity_gate_pcm: f64,
}

/// Canonical ORNL `MSRE` benchmark configuration loaded from JSON.
#[derive(Clone, Debug, Deserialize, PartialEq)]
pub struct MsreBenchmarkConfig {
    /// Schema version tag.
    pub schema_version: String,
    /// Benchmark name.
    pub name: String,
    /// Primary literature reference.
    pub reference: String,
    /// Molten salt composition label (`"Flibe"`).
    pub salt_composition: String,
    /// Primary-loop operating pressure `[Pa]`.
    pub pressure_pa: f64,
    /// Nominal average fuel-salt temperature `[K]`.
    pub nominal_temp_k: f64,
    /// Minimum core inlet fuel-salt temperature `[K]`.
    pub min_salt_temp_k: f64,
    /// Maximum core outlet fuel-salt temperature `[K]`.
    pub max_salt_temp_k: f64,
    /// Peak Hastelloy-N vessel wall temperature `[K]`.
    pub peak_vessel_temp_k: f64,
    /// Active core radius `[cm]`.
    pub core_radius_cm: f64,
    /// Active core height `[cm]`.
    pub core_height_cm: f64,
    /// Radial mesh divisions.
    pub nr: usize,
    /// Axial mesh divisions.
    pub nz: usize,
    /// Mean in-core salt residence time `tau_core` `[s]`.
    pub tau_core_s: f64,
    /// External primary-loop transit time `tau_loop` `[s]`.
    pub tau_loop_s: f64,
    /// Nominal rated thermal power `[MWth]`.
    pub thermal_power_mwth: f64,
    /// Static 6-group `U-235` delayed-neutron fraction `[pcm]`.
    pub expected_beta_static_pcm: f64,
    /// Reference ORNL experimental circulating-fuel `beta_eff` loss `[pcm]`.
    pub expected_beta_circulating_pcm: f64,
    /// Reference fuel-salt temperature reactivity coefficient `[pcm/K]`.
    pub expected_temp_coeff_pcm_per_k: f64,
    /// Safety and validation limits.
    pub limits: MsreLimitsSpec,
}

/// Summary outputs produced by the runnable ORNL `MSRE` study.
#[derive(Clone, Debug, PartialEq)]
pub struct MsreStudySummary {
    /// Benchmark identifier.
    pub name: String,
    /// Number of finite-volume cells in the cylindrical `RZ` mesh.
    pub n_cells: usize,
    /// Forward `k_eff` at nominal temperature.
    pub keff_nominal: f64,
    /// Adjoint `k_eff` at nominal temperature.
    pub keff_adj: f64,
    /// Forward/adjoint eigenvalue duality mismatch `[pcm]`.
    pub adj_mismatch_pcm: f64,
    /// Forward `k_eff` at `+50 K` thermally expanded fuel-salt state.
    pub keff_hot: f64,
    /// Effective fuel-salt temperature reactivity coefficient `[pcm/K]`.
    pub temp_coeff_pcm_per_k: f64,
    /// Static delayed-neutron fraction `[pcm]`.
    pub beta_static_pcm: f64,
    /// Circulating-fuel effective delayed-neutron fraction `[pcm]`.
    pub beta_circulating_pcm: f64,
    /// Delayed-neutron reactivity lost to external-loop decay `[pcm]`.
    pub beta_loss_pcm: f64,
    /// Retained fraction `beta_eff / beta_static`.
    pub beta_retention_fraction: f64,
    /// `SaltEos::flibe()` nominal density `[kg/m^3]`.
    pub flibe_density_kg_m3: f64,
    /// `SaltEos::flibe()` thermal conductivity `[W/(m*K)]`.
    pub flibe_conductivity_w_mk: f64,
    /// `SaltEos::flibe()` boiling temperature `[K]`.
    pub flibe_boiling_k: f64,
    /// Evaluated freezing, boiling, and Hastelloy-N vessel margins.
    pub safety_margins: MsrSafetyMargins,
}

// - functions section                                                                - //

/// Returns the default path to `msre_core.json` relative to the crate root.
///
/// # Examples
///
/// ```
/// let p = msre_model::default_config_path();
/// assert_eq!(p.file_name().and_then(|s| s.to_str()), Some("msre_core.json"));
/// ```
#[must_use]
pub fn default_config_path() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join(DEFAULT_CONFIG_REL)
}

/// Loads and parses `msre_core.json` from `cfg_path`.
///
/// # Errors
/// Returns [`MsrError::InvalidSpec`] if reading or JSON deserialization fails.
pub fn load_msre_config(cfg_path: &Path) -> Result<MsreBenchmarkConfig> {
    let raw = fs::read_to_string(cfg_path).map_err(|err| {
        MsrError::InvalidSpec(format!(
            "failed to read MSRE config {}: {err}",
            cfg_path.display()
        ))
    })?;
    serde_json::from_str(&raw).map_err(|err| {
        MsrError::InvalidSpec(format!(
            "failed to parse MSRE config {}: {err}",
            cfg_path.display()
        ))
    })
}

/// Runs the ORNL `MSRE` `FLiBe` neutronics, precursor-drift, and safety-margin study.
///
/// # Examples
///
/// ```
/// let s = msre_model::run_msre_study(&msre_model::default_config_path())?;
/// assert_eq!(s.n_cells, 16);
/// assert!(s.temp_coeff_pcm_per_k < 0.0);
/// assert!(s.beta_circulating_pcm < s.beta_static_pcm);
/// assert!(s.safety_margins.all_within_limits);
/// # Ok::<(), Box<dyn std::error::Error>>(())
/// ```
///
/// # Errors
/// Returns [`MsrError`] if config loading, mesh construction, eigenvalue solves, precursor
/// drift evaluation, or salt EOS checks fail.
pub fn run_msre_study(cfg_path: &Path) -> Result<MsreStudySummary> {
    let cfg = load_msre_config(cfg_path)?;
    let r_edges_cm = uniform_edges(cfg.core_radius_cm, cfg.nr)?;
    let z_edges_cm = uniform_edges(cfg.core_height_cm, cfg.nz)?;
    let n_cells = cfg.nr * cfg.nz;

    let static_drift = PrecursorDriftParams::u235_six_group(cfg.tau_core_s, 0.0)?;
    let circ_drift =
        PrecursorDriftParams::u235_six_group(cfg.tau_core_s, cfg.tau_loop_s)?;
    let b_static = effective_beta_eff(&static_drift)?;
    let b_circ = effective_beta_eff(&circ_drift)?;

    let spec = MsrCoreSpec::try_new(
        cfg.name.clone(),
        MsrGeometryKind::CylindricalRz {
            r_edges_cm,
            z_edges_cm,
            cell_regions: vec![0_usize; n_cells],
            default_bc: BoundaryCond::Vacuum,
        },
        SaltComposition::Flibe,
        cfg.pressure_pa,
        circ_drift,
    )?;
    let pipe = MsrPipeline::new(spec);

    let eig_cfg = MsrEigenConfig {
        mode: TransportMode::DiffusionP1,
        k_tol: 1.0e-9,
        flux_tol: 1.0e-10,
        max_outer: 300,
        solve_adjoint: true,
        allow_upscatter: true,
        temp_k: cfg.nominal_temp_k,
    };

    let dt_k = 50.0_f64;
    let eos = SaltEos::flibe();
    let p = Pascal::new(cfg.pressure_pa);
    let rho_nom = eos.density(Kelvin::new(cfg.nominal_temp_k), p)?;
    let rho_hot = eos.density(Kelvin::new(cfg.nominal_temp_k + dt_k), p)?;
    let k_flibe = eos.thermal_conductivity(Kelvin::new(cfg.nominal_temp_k), p)?;
    let t_boil = eos.saturation_temp(p)?.get();

    // Scale fuel-salt macroscopic fission & absorption cross sections by the FLiBe density ratio
    // `rho(T + 50 K) / rho(T)` while keeping solid graphite moderator terms invariant.
    let xs_nom = two_group_msre_xs(n_cells, 1.0)?;
    let xs_hot = two_group_msre_xs(n_cells, rho_hot / rho_nom)?;

    let out_nom = pipe.solve_steady_eigen(&xs_nom, &eig_cfg)?;
    let out_hot = pipe.solve_steady_eigen(
        &xs_hot,
        &MsrEigenConfig {
            solve_adjoint: false,
            temp_k: cfg.nominal_temp_k + dt_k,
            ..eig_cfg
        },
    )?;

    let keff_adj = out_nom.keff_adj.unwrap_or(out_nom.keff);
    let adj_mismatch_pcm = out_nom.adj_mismatch_pcm.unwrap_or(0.0);
    let drho_pcm = (1.0 / out_nom.keff - 1.0 / out_hot.keff) * 1.0e5;
    let temp_coeff_pcm_per_k = drho_pcm / dt_k;

    let limits = MsrSafetyLimits {
        min_freeze_margin_k: cfg.limits.min_freeze_margin_k,
        min_boiling_margin_k: cfg.limits.min_boiling_margin_k,
        max_vessel_temp_k: cfg.limits.max_vessel_temp_k,
    };
    let safety_margins = pipe.evaluate_safety_margins(
        cfg.min_salt_temp_k,
        cfg.max_salt_temp_k,
        cfg.peak_vessel_temp_k,
        limits,
    )?;

    Ok(MsreStudySummary {
        name: cfg.name,
        n_cells,
        keff_nominal: out_nom.keff,
        keff_adj,
        adj_mismatch_pcm,
        keff_hot: out_hot.keff,
        temp_coeff_pcm_per_k,
        beta_static_pcm: b_static.beta_eff_total * 1.0e5,
        beta_circulating_pcm: b_circ.beta_eff_total * 1.0e5,
        beta_loss_pcm: b_circ.lost_beta_pcm,
        beta_retention_fraction: b_circ.retention_fraction,
        flibe_density_kg_m3: rho_nom,
        flibe_conductivity_w_mk: k_flibe,
        flibe_boiling_k: t_boil,
        safety_margins,
    })
}

fn uniform_edges(extent_cm: f64, n: usize) -> Result<Vec<f64>> {
    if n == 0 || !extent_cm.is_finite() || extent_cm <= 0.0 {
        return Err(MsrError::InvalidSpec(
            "MSRE mesh extent must be > 0 and cell count >= 1".to_string(),
        ));
    }
    let n_u32 = u32::try_from(n).map_err(|_| {
        MsrError::InvalidSpec("MSRE mesh cell count overflow".to_string())
    })?;
    let step = extent_cm / f64::from(n_u32);
    let mut edges = Vec::with_capacity(n + 1);
    for idx in 0..=n {
        let i_u32 = u32::try_from(idx)
            .map_err(|_| MsrError::InvalidSpec("MSRE mesh edge overflow".to_string()))?;
        edges.push(step * f64::from(i_u32));
    }
    Ok(edges)
}

fn two_group_msre_xs(n_cells: usize, salt_density_ratio: f64) -> Result<MacroXsField> {
    let mut st = MacroXsState::zeros(2, 1);
    // Graphite moderates neutrons; fuel-salt nuclides scale linearly with salt density ratio.
    let sig_t = [0.210, 0.360];
    let sig_a_fuel = [0.008 * salt_density_ratio, 0.052 * salt_density_ratio];
    let sig_a_graphite = [0.000_2, 0.002_5];
    let sig_a = [
        sig_a_fuel[0] + sig_a_graphite[0],
        sig_a_fuel[1] + sig_a_graphite[1],
    ];
    let nu_sig_f = [0.013 * salt_density_ratio, 0.098 * salt_density_ratio];
    st.sig_t.copy_from_slice(&sig_t);
    st.sig_tr.copy_from_slice(&sig_t);
    st.sig_t2.copy_from_slice(&sig_t);
    st.d0
        .copy_from_slice(&[1.0 / (3.0 * sig_t[0]), 1.0 / (3.0 * sig_t[1])]);
    st.d2
        .copy_from_slice(&[9.0 / (35.0 * sig_t[0]), 9.0 / (35.0 * sig_t[1])]);
    st.sig_a.copy_from_slice(&sig_a);
    st.nu_sig_f.copy_from_slice(&nu_sig_f);
    st.chi.copy_from_slice(&[1.0, 0.0]);
    st.chi_p.copy_from_slice(&[1.0, 0.0]);
    st.chi_d.copy_from_slice(&[1.0, 0.0]);
    st.beta_i.copy_from_slice(&[0.006_502]);
    st.inv_vel.copy_from_slice(&[1.0e-9, 2.5e-7]);
    let down = 0.028;
    let up = 0.001_5;
    st.sig_s0 = Arc::new(CsrMatrixF64 {
        n_rows: 2,
        n_cols: 2,
        indptr: vec![0, 2, 4],
        indices: vec![0, 1, 0, 1],
        values: vec![
            (sig_t[0] - sig_a[0] - down).max(0.0),
            up,
            down,
            (sig_t[1] - sig_a[1] - up).max(0.0),
        ],
    });
    Ok(MacroXsField::from_single_state(n_cells, 2, 1, st)?)
}

// - tests section                                                                    - //

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn msre_flibe_precursor_drift_margins_and_negative_temp_coeff() -> Result<()> {
        let s = run_msre_study(&default_config_path())?;
        assert_eq!(s.n_cells, 16);
        assert!(s.keff_nominal > 0.5 && s.keff_nominal.is_finite());
        assert!(s.adj_mismatch_pcm < 1.0);
        assert!(s.beta_static_pcm > 640.0 && s.beta_static_pcm < 660.0);
        // Circulating loop (tau_c=8.46s, tau_l=16.73s) loses ~241 pcm (near ORNL ~212 pcm).
        assert!(s.beta_loss_pcm > 190.0 && s.beta_loss_pcm < 280.0);
        assert!(s.beta_circulating_pcm < s.beta_static_pcm);
        assert!(s.temp_coeff_pcm_per_k < 0.0);
        assert!(s.safety_margins.all_within_limits);
        assert!(s.flibe_density_kg_m3 > 1_800.0);
        assert!(s.flibe_boiling_k > 1_600.0);
        Ok(())
    }
}
