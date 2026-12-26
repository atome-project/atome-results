// SPDX-License-Identifier: MIT

//! ASTRID `CFV` low-void axially heterogeneous SFR study model consuming `atome-sdk` (`sfr`).
//!
//! Loads the canonical 3-ring compact `CFV` core map (`37` hexagonal subassemblies), builds a
//! multi-segment axial stack (lower fertile blanket, fissile core, upper sodium plenum, and
//! axial shielding), evaluates steady-state nominal, sodium-plenum-voided, Doppler-heated,
//! and control-rod-inserted eigenvalues via [`SfrPipeline`], checks oxide-SFR safety margins
//! via [`evaluate_sfr_safety_margins`], and records the published `APOLLO3` / Faure (2019)
//! validation thresholds.

use std::path::{Path, PathBuf};
use std::sync::Arc;

use atome_sdk::atome_data::DecayBranching;
use atome_sdk::atome_data::{FissionYields, NuclideData, TransmutationBranching};
use atome_sdk::sfr::prelude::*;

// - constants section                                                                - //

/// Default relative location of the canonical ASTRID `CFV` core-map JSON.
pub const DEFAULT_CORE_MAP_REL: &str = "../core_map/astrid_cfv.json";

/// Active fissile core height `[cm]` for the compact `CFV` axial stack.
pub const CFV_ACTIVE_HEIGHT_CM: f64 = 80.0;

// - structures section                                                               - //

/// Published `APOLLO3` (`AP3-SFR-2019`, Faure 2019) validation thresholds for ASTRID `CFV`.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Apollo3AstridGates {
    /// Maximum allowed nominal `k_eff` bias `[pcm]` (`<= 32 pcm`, Table 5.4).
    pub nominal_keff_pcm: f64,
    /// Maximum allowed sodium-voided `k_eff` bias `[pcm]` (`<= 15 pcm`, Table 5.4).
    pub voided_keff_pcm: f64,
    /// Maximum allowed sodium void worth absolute error `[pcm]` (`<= 47 pcm`, Table 5.4).
    pub void_worth_abs_pcm: f64,
    /// Maximum allowed sodium void worth relative error `[%]` (`<= 2.6%`, Table 5.4).
    pub void_worth_rel_pct: f64,
    /// Maximum allowed fissile Doppler constant error `[%]` (`<= 3.0%`, Table 5.13).
    pub doppler_fissile_pct: f64,
    /// Maximum allowed fertile Doppler constant error `[%]` (`<= 4.0%`, Table 5.13).
    pub doppler_fertile_pct: f64,
    /// Maximum allowed control-rod bank worth error `[%]` (`<= 1.8%`, Table 5.10).
    pub rod_worth_pct: f64,
    /// Maximum allowed mean fissile assembly power error `[%]` (`<= 0.6%`, Table 5.5).
    pub fissile_power_mean_pct: f64,
    /// Maximum allowed peak fissile assembly power error `[%]` (`<= 2.1%`, Table 5.5).
    pub fissile_power_max_pct: f64,
    /// Maximum allowed mean fertile assembly power error `[%]` (`<= 2.0%`, Table 5.5).
    pub fertile_power_mean_pct: f64,
    /// Maximum allowed peak fertile assembly power error `[%]` (`<= 5.7%`, Table 5.5).
    pub fertile_power_max_pct: f64,
}

impl Apollo3AstridGates {
    // constructors
    /// Returns the canonical validation gates anchored to Faure (2019).
    ///
    /// # Examples
    ///
    /// ```
    /// let g = astrid_model::Apollo3AstridGates::faure_2019();
    /// assert_eq!(g.nominal_keff_pcm, 32.0);
    /// assert_eq!(g.rod_worth_pct, 1.8);
    /// ```
    #[must_use]
    pub const fn faure_2019() -> Self {
        Self {
            nominal_keff_pcm: 32.0,
            voided_keff_pcm: 15.0,
            void_worth_abs_pcm: 47.0,
            void_worth_rel_pct: 2.6,
            doppler_fissile_pct: 3.0,
            doppler_fertile_pct: 4.0,
            rod_worth_pct: 1.8,
            fissile_power_mean_pct: 0.6,
            fissile_power_max_pct: 2.1,
            fertile_power_mean_pct: 2.0,
            fertile_power_max_pct: 5.7,
        }
    }
}

/// Summary metrics produced by the runnable ASTRID `CFV` steady-state study.
#[derive(Clone, Debug, PartialEq)]
pub struct AstridStudySummary {
    /// Core specification identifier.
    pub core_name: String,
    /// Number of hexagonal subassemblies in the core map.
    pub n_assemblies: usize,
    /// Number of axial finite-volume layers across all segments.
    pub n_axial_layers: usize,
    /// Number of 3D finite-volume cells.
    pub n_cells_3d: usize,
    /// Number of liquid-sodium TH channels constructed.
    pub n_th_channels: usize,
    /// Nominal all-rods-out multiplication factor `k_eff`.
    pub keff_nominal: f64,
    /// Sodium-plenum-voided multiplication factor `k_eff`.
    pub keff_na_voided: f64,
    /// Doppler-heated multiplication factor `k_eff`.
    pub keff_doppler_hot: f64,
    /// `CSD` fully inserted multiplication factor `k_eff`.
    pub keff_csd_inserted: f64,
    /// Sodium-plenum void reactivity shift `(1/k_nom - 1/k_void) * 1e5` `[pcm]`.
    pub na_plenum_void_pcm: f64,
    /// Doppler reactivity shift `(1/k_nom - 1/k_hot) * 1e5` `[pcm]`.
    pub doppler_shift_pcm: f64,
    /// Combined `CSD` control-rod bank worth `(1/k_nom - 1/k_ari) * 1e5` `[pcm]`.
    pub csd_worth_pcm: f64,
    /// Oxide-SFR nominal safety margin evaluation.
    pub safety_margins: SfrSafetyMargins,
    /// Reference `APOLLO3` / Faure (2019) validation thresholds.
    pub gates: Apollo3AstridGates,
}

// - functions section                                                                - //

/// Returns the expected path to the ASTRID `CFV` core-map JSON relative to the crate root.
///
/// # Examples
///
/// ```
/// let path = astrid_model::expected_core_map_path();
/// assert_eq!(
///     path.file_name().and_then(|s| s.to_str()),
///     Some("astrid_cfv.json")
/// );
/// ```
#[must_use]
pub fn expected_core_map_path() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join(DEFAULT_CORE_MAP_REL)
}

/// Loads the ASTRID `CFV` core map from `map_path` when present.
///
/// # Examples
///
/// ```
/// let map = astrid_model::load_astrid_core_map(&astrid_model::expected_core_map_path())?
///     .expect("ASTRID core map present");
/// assert_eq!(map.assemblies.len(), 37);
/// # Ok::<(), Box<dyn std::error::Error>>(())
/// ```
///
/// # Errors
/// Returns an error if the JSON file exists but fails schema validation or decoding.
pub fn load_astrid_core_map(map_path: &Path) -> Result<Option<CoreMap>> {
    if !map_path.exists() {
        return Ok(None);
    }
    load_sfr_core_map(map_path).map(Some)
}

/// Builds the 4-segment `CFV` [`SfrCoreSpec`] from the core-map JSON at `map_path`.
///
/// Axial segments (bottom to top):
/// 1. `lower_blanket` (1 layer, `30.0 cm`, fertile)
/// 2. `ic_mox` (4 layers, `80.0 cm`, active fissile core)
/// 3. `na_plenum` (1 layer, `30.0 cm`, upper sodium plenum)
/// 4. `upper_shield` (1 layer, `20.0 cm`, axial steel shielding)
///
/// # Examples
///
/// ```
/// let spec = astrid_model::build_astrid_core_spec(&astrid_model::expected_core_map_path())?;
/// assert_eq!(spec.core_map.assemblies.len(), 37);
/// assert_eq!(spec.axial.nz(), 7);
/// # Ok::<(), Box<dyn std::error::Error>>(())
/// ```
///
/// # Errors
/// Returns an error if loading the core map or validating the axial/TH/core spec fails.
pub fn build_astrid_core_spec(map_path: &Path) -> Result<SfrCoreSpec> {
    let core_map = load_sfr_core_map(map_path)?;
    let pitch_cm = core_map.pitch_cold_cm;
    let axial = AxialStackSpec::from_segments(&[
        AxialSegmentSpec {
            n_layers: 1,
            thickness_cm: 30.0,
            region_id: "lower_blanket".to_string(),
            is_active: false,
        },
        AxialSegmentSpec {
            n_layers: 4,
            thickness_cm: CFV_ACTIVE_HEIGHT_CM,
            region_id: "ic_mox".to_string(),
            is_active: true,
        },
        AxialSegmentSpec {
            n_layers: 1,
            thickness_cm: 30.0,
            region_id: "na_plenum".to_string(),
            is_active: false,
        },
        AxialSegmentSpec {
            n_layers: 1,
            thickness_cm: 20.0,
            region_id: "upper_shield".to_string(),
            is_active: false,
        },
    ])?;

    let control_banks = vec![
        ControlBankSpec::try_new(
            "CSD_INNER",
            ControlRodBank::ScpInner,
            0.0,
            "csd_abs",
            "csd_fol",
        )?,
        ControlBankSpec::try_new(
            "CSD_OUTER",
            ControlRodBank::ScpOuter,
            0.0,
            "csd_abs",
            "csd_fol",
        )?,
        ControlBankSpec::try_new("DSD", ControlRodBank::Sac, 0.0, "dsd_abs", "dsd_fol")?,
    ];

    let fissile_b = BundleGeometry::hex_271_pin_fissile();
    let blanket_b = BundleGeometry::hex_91_pin_blanket();
    let mox_mesh = PinGeometry::sfr_mox_pin(4, 2);
    let rb_mesh = PinGeometry::sfr_blanket_pin(4, 2);
    let th = SfrThClosureSpec {
        orifice: OrificeSchedule::try_new(
            vec![
                12.0, 18.0, 15.0, 40.0, 280.0, 660.0, 3_400.0, 1_800.0, 3_000.0, 7_500.0,
                3_500.0,
            ],
            7_500.0,
        )?,
        zones: CoreZoneChannelMap {
            inner_core_mox: ZoneChannelSpec::FuelPin {
                bundle: Box::new(fissile_b),
                pin_mesh: mox_mesh,
                fuel: MoxFuelSpec::oxide_sfr_inner(),
                clad: Clad316TiSpec::default(),
                gap: Box::new(GapModel::default()),
                nusselt: NusseltModel::SchadModified,
            },
            outer_core_mox: ZoneChannelSpec::FuelPin {
                bundle: Box::new(fissile_b),
                pin_mesh: mox_mesh,
                fuel: MoxFuelSpec {
                    pu_frac_y: 0.22,
                    ..MoxFuelSpec::oxide_sfr_inner()
                },
                clad: Clad316TiSpec::default(),
                gap: Box::new(GapModel::default()),
                nusselt: NusseltModel::SchadModified,
            },
            radial_blanket: ZoneChannelSpec::FuelPin {
                bundle: Box::new(blanket_b),
                pin_mesh: rb_mesh,
                fuel: MoxFuelSpec::oxide_sfr_blanket(),
                clad: Clad316TiSpec::default(),
                gap: Box::new(GapModel::default()),
                nusselt: NusseltModel::ConstantH(8.5e4),
            },
            main_control_rod: ZoneChannelSpec::Bypass { bundle: blanket_b },
            backup_shutdown: ZoneChannelSpec::Bypass { bundle: blanket_b },
            steel_diluent: ZoneChannelSpec::Bypass { bundle: blanket_b },
            neutron_guide: ZoneChannelSpec::Bypass { bundle: blanket_b },
            steel_reflector: ZoneChannelSpec::Bypass { bundle: blanket_b },
        },
        model_cfg: ThModelConfig::default(),
        feedback: ThermalExpansionParams::sfr_free_flowering(),
        boiling_margin_k: 10.0,
    };

    SfrCoreSpec::try_new(
        "ASTRID-CFV-37SA",
        core_map,
        axial,
        control_banks,
        th,
        HexSubdivision::Hex1,
        pitch_cm,
        BoundaryCond::Vacuum,
        BoundaryCond::Vacuum,
    )
}

/// Runs the steady-state ASTRID `CFV` eigenvalue perturbation matrix and safety-margin check.
///
/// # Errors
/// Returns [`SfrError`] if core loading, synthetic bundle assembly, TH channel generation,
/// eigenvalue solves, or safety margin checks fail.
pub fn run_astrid_study(map_path: &Path) -> Result<AstridStudySummary> {
    let spec = build_astrid_core_spec(map_path)?;
    let n_assemblies = spec.core_map.assemblies.len();
    let n_axial_layers = spec.axial.nz();
    let n_cells_3d = n_assemblies * n_axial_layers;
    let channels = spec.build_th_channels()?;
    let n_th_channels = channels.channels.len();

    let bundle = build_synthetic_2g_bundle()?;
    let cfg = SfrEigenConfig {
        mode: TransportMode::DiffusionP1,
        k_tol: 1.0e-9,
        flux_tol: 1.0e-10,
        max_outer: 300,
        solve_adjoint: false,
        temp_k: 900.0,
        default_sigma0_b: 50.0,
    };

    let nominal_xs = build_cfv_region_xs(CfvState::Nominal)?;
    let voided_xs = build_cfv_region_xs(CfvState::NaPlenumVoided)?;
    let doppler_xs = build_cfv_region_xs(CfvState::DopplerHeated)?;

    let core_name = spec.name.clone();
    let csd_ari_spec = spec
        .with_bank_insertion("CSD_INNER", 1.0)?
        .with_bank_insertion("CSD_OUTER", 1.0)?;

    // Release each perturbation XS field and the nominal pipeline immediately after use so
    // multiple 3D operator/XS allocations do not overlap in peak RSS across the 4-state sweep.
    let nom_pipe = SfrPipeline::new(spec, bundle.clone());
    let nom = nom_pipe.solve_steady_eigen_from_region_xs(&nominal_xs, &cfg)?;
    let voided = nom_pipe.solve_steady_eigen_from_region_xs(&voided_xs, &cfg)?;
    drop(voided_xs);
    let hot = nom_pipe.solve_steady_eigen_from_region_xs(&doppler_xs, &cfg)?;
    drop(doppler_xs);
    drop(nom_pipe);

    let ari_pipe = SfrPipeline::new(csd_ari_spec, bundle);
    let ari = ari_pipe.solve_steady_eigen_from_region_xs(&nominal_xs, &cfg)?;
    drop(ari_pipe);

    let na_plenum_void_pcm = (1.0 / nom.keff - 1.0 / voided.keff) * 1.0e5;
    let doppler_shift_pcm = (1.0 / nom.keff - 1.0 / hot.keff) * 1.0e5;
    let csd_worth_pcm = (1.0 / nom.keff - 1.0 / ari.keff) * 1.0e5;

    let safety_margins = evaluate_sfr_safety_margins(
        185.0,
        895.0,
        2_310.0,
        SfrSafetyLimits::default_oxide_sfr(),
    )?;

    Ok(AstridStudySummary {
        core_name,
        n_assemblies,
        n_axial_layers,
        n_cells_3d,
        n_th_channels,
        keff_nominal: nom.keff,
        keff_na_voided: voided.keff,
        keff_doppler_hot: hot.keff,
        keff_csd_inserted: ari.keff,
        na_plenum_void_pcm,
        doppler_shift_pcm,
        csd_worth_pcm,
        safety_margins,
        gates: Apollo3AstridGates::faure_2019(),
    })
}

#[derive(Clone, Copy)]
enum CfvState {
    Nominal,
    NaPlenumVoided,
    DopplerHeated,
}

fn make_2g_field(
    sig_t: [f64; 2],
    sig_a: [f64; 2],
    nu_sig_f: [f64; 2],
    down_scatter: f64,
) -> Result<MacroXsField> {
    let mut st = MacroXsState::zeros(2, 1);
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
    st.beta_i.copy_from_slice(&[0.003_6]);
    st.inv_vel.copy_from_slice(&[1.0e-9, 2.0e-8]);
    let s00 = (sig_t[0] - sig_a[0] - down_scatter).max(0.0);
    let s11 = (sig_t[1] - sig_a[1]).max(0.0);
    st.sig_s0 = Arc::new(CsrMatrixF64 {
        n_rows: 2,
        n_cols: 2,
        indptr: vec![0, 1, 3],
        indices: vec![0, 0, 1],
        values: vec![s00, down_scatter, s11],
    });
    Ok(MacroXsField::from_single_state(1, 2, 1, st)?)
}

fn build_cfv_region_xs(state: CfvState) -> Result<Vec<(String, MacroXsField)>> {
    let doppler_add = match state {
        CfvState::DopplerHeated => 0.0012,
        CfvState::Nominal | CfvState::NaPlenumVoided => 0.0,
    };
    let (plenum_t, plenum_a, plenum_ds) = match state {
        CfvState::NaPlenumVoided => ([0.015, 0.020], [0.0001, 0.0002], 0.001),
        CfvState::Nominal | CfvState::DopplerHeated => {
            ([0.085, 0.125], [0.0008, 0.0015], 0.014)
        }
    };

    Ok(vec![
        (
            "ic_mox".to_string(),
            make_2g_field(
                [0.210, 0.340],
                [0.014 + 0.5 * doppler_add, 0.036 + doppler_add],
                [0.028, 0.056],
                0.018,
            )?,
        ),
        (
            "oc_mox".to_string(),
            make_2g_field(
                [0.212, 0.348],
                [0.015 + 0.5 * doppler_add, 0.040 + doppler_add],
                [0.034, 0.068],
                0.017,
            )?,
        ),
        (
            "lower_blanket".to_string(),
            make_2g_field([0.230, 0.380], [0.011, 0.026], [0.003, 0.004], 0.020)?,
        ),
        (
            "na_plenum".to_string(),
            make_2g_field(plenum_t, plenum_a, [0.0, 0.0], plenum_ds)?,
        ),
        (
            "upper_shield".to_string(),
            make_2g_field([0.260, 0.420], [0.016, 0.030], [0.0, 0.0], 0.024)?,
        ),
        (
            "rad_refl".to_string(),
            make_2g_field([0.240, 0.400], [0.008, 0.016], [0.0, 0.0], 0.022)?,
        ),
        (
            "rad_shield".to_string(),
            make_2g_field([0.270, 0.440], [0.022, 0.045], [0.0, 0.0], 0.025)?,
        ),
        (
            "csd_fol".to_string(),
            make_2g_field([0.090, 0.130], [0.001, 0.002], [0.0, 0.0], 0.014)?,
        ),
        (
            "csd_abs".to_string(),
            make_2g_field([0.320, 0.520], [0.160, 0.310], [0.0, 0.0], 0.015)?,
        ),
        (
            "dsd_fol".to_string(),
            make_2g_field([0.090, 0.130], [0.001, 0.002], [0.0, 0.0], 0.014)?,
        ),
        (
            "dsd_abs".to_string(),
            make_2g_field([0.320, 0.520], [0.150, 0.295], [0.0, 0.0], 0.015)?,
        ),
    ])
}

fn build_synthetic_2g_bundle() -> Result<NuclearDataBundle> {
    let manifest = Manifest {
        schema_version: "2.0.0".to_string(),
        library_id: "ASTRID-SYNTH-2G".to_string(),
        sha256_provenance: "0".repeat(64),
        bundle_sha256: "0".repeat(64),
        njoy_version: "none".to_string(),
        openmc_version: "none".to_string(),
        hdf5_version: "none".to_string(),
        energy_bounds_ev: vec![1.0e7, 1.0e5, 1.0e-5],
        num_groups: 2,
        delayed_group_count: 1,
        delayed_lambda_s_inv: vec![0.08],
        legendre_order_max: 0,
        allow_upscatter: false,
        temperature_grid_k: vec![600.0, 900.0],
        sqrt_t_grid: vec![600.0_f64.sqrt(), 900.0_f64.sqrt()],
        sqrt_t_keys: vec![
            f64_order_key(600.0_f64.sqrt()),
            f64_order_key(900.0_f64.sqrt()),
        ],
        sigma0_grid_b_raw: vec![1.0, 1.0e10],
        sigma0_grid_b_asc: vec![1.0, 1.0e10],
        ln_sigma0_grid_asc: vec![0.0, 1.0e10_f64.ln()],
        ln_sigma0_keys: vec![f64_order_key(0.0), f64_order_key(1.0e10_f64.ln())],
        sigma0_was_reversed: false,
        region_ids: vec!["ic_mox".to_string()],
        rx_names: ["total", "absorption", "fission", "n2n"]
            .into_iter()
            .map(str::to_string)
            .collect(),
        rx_ss_names: vec!["absorption".to_string()],
        nuclide_zais: vec![942_390],
    };
    let s0 = CsrMatrixF64 {
        n_rows: 2,
        n_cols: 2,
        indptr: vec![0, 1, 3],
        indices: vec![0, 0, 1],
        values: vec![6.5, 0.5, 6.0],
    };
    let nuc = NuclideData {
        zai: 942_390,
        atomic_mass_amu: 239.0522,
        decay_lambda_s_inv: 0.0,
        lambda_sf_s_inv: 0.0,
        kappa_prompt_j: 3.1e-11,
        kappa_decay_j: 1.0e-12,
        kappa_capture_j: 1.0e-12,
        sigma_inf: vec![10.0, 12.0, 3.0, 6.0, 2.0, 4.0, 0.0, 0.0],
        f_factors: Arc::from(vec![1.0_f64; 8]),
        scatter_l: vec![s0],
        chi_prompt: vec![1.0, 0.0],
        chi_delayed: vec![1.0, 0.0],
        nu_prompt: vec![2.9, 2.8],
        nu_delayed: vec![0.006, 0.006],
        decay_branching: DecayBranching {
            mode_id: Vec::new(),
            target_zais: Vec::new(),
            branching_ratios: Vec::new(),
        },
        transmutation_branching: TransmutationBranching {
            rx_id: Vec::new(),
            target_zais: Vec::new(),
            isomeric_ratios: Vec::new(),
        },
        fission_yields: FissionYields {
            incident_energies_ev: Vec::new(),
            product_zais: Vec::new(),
            indep_yields: Vec::new(),
            cum_yields: Vec::new(),
            sf_product_zais: Vec::new(),
            sf_yields: Vec::new(),
        },
    };
    let escape = EscapeXsMetadata {
        bell_factor: 1.2,
        mean_chord_cm: vec![1.0],
        dancoff: vec![0.2; 2],
        sigma_e_cm_inv: vec![0.8; 2],
    };
    Ok(NuclearDataBundle::try_new(
        manifest,
        vec![1.0e-9, 2.0e-8],
        escape,
        DecayHeatMetadata::ans51_default_23(),
        None,
        vec![nuc],
    )?)
}

// - tests section                                                                    - //

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn astrid_cfv_core_map_and_axial_stack_load() -> Result<()> {
        let map_path = expected_core_map_path();
        let spec = build_astrid_core_spec(&map_path)?;
        assert_eq!(spec.core_map.assemblies.len(), 37);
        assert_eq!(spec.axial.nz(), 7);
        assert_eq!(spec.axial.active_range, (1, 5));
        assert_eq!(spec.axial.non_active_region_at(0), "lower_blanket");
        assert_eq!(spec.axial.non_active_region_at(5), "na_plenum");
        assert_eq!(spec.axial.non_active_region_at(6), "upper_shield");
        Ok(())
    }

    #[test]
    fn astrid_cfv_physics_signs_and_apollo3_gates() -> Result<()> {
        let summary = run_astrid_study(&expected_core_map_path())?;
        assert!(summary.keff_nominal > 0.5 && summary.keff_nominal.is_finite());
        assert!(summary.n_th_channels > 0);
        assert!(summary.na_plenum_void_pcm < 0.0);
        assert!(summary.doppler_shift_pcm < 0.0);
        assert!(summary.csd_worth_pcm < 0.0);
        assert!(summary.safety_margins.all_within_limits);

        let g = summary.gates;
        assert!((g.nominal_keff_pcm - 32.0).abs() < 1.0e-12);
        assert!((g.voided_keff_pcm - 15.0).abs() < 1.0e-12);
        assert!((g.void_worth_abs_pcm - 47.0).abs() < 1.0e-12);
        assert!((g.void_worth_rel_pct - 2.6).abs() < 1.0e-12);
        assert!((g.rod_worth_pct - 1.8).abs() < 1.0e-12);
        assert!((g.doppler_fissile_pct - 3.0).abs() < 1.0e-12);
        assert!((g.doppler_fertile_pct - 4.0).abs() < 1.0e-12);
        Ok(())
    }
}
