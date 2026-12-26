// SPDX-License-Identifier: MIT

//! Superphénix, Phénix, and OECD/NEA SFR plant presets moved out of `atome-core`.

use std::fs;
use std::path::Path;

use atome_data::AxialZoneKind;
use atome_data::{
    AssemblyEntry, AssemblyZone, ControlRodBank, CoreMap, DataError,
    canonical_sector120_coord, hex_ring_of,
};
use atome_io::IoError;
use atome_kernel::hexgeom::hex_patch_count;
use atome_th::{
    BundleGeometry, Clad316TiSpec, CoreZoneChannelMap, GapModel, MoxFuelSpec,
    MultiChannelThModel, NusseltModel, OrificeSchedule, PinGeometry, ThError,
    ThModelConfig, ZoneChannelSpec, build_core_channels,
};
use serde::Serialize;

// - constants section                                                                - //

const SPX_IC_RING9_SECTOR: [(i32, i32); 2] = [(5, 4), (-5, 9)];
const SPX_IC_EXCL_RING8_SECTOR: [(i32, i32); 2] = [(0, 8), (-8, 8)];
const SPX_OC_EXCL_RING11_SECTOR: [(i32, i32); 2] = [(0, 11), (-11, 11)];
const SPX_OC_RING12_SECTOR: [(i32, i32); 3] = [(5, 7), (6, 6), (7, 5)];
const SPX_NEUTRON_GUIDE_SECTOR: [(i32, i32); 1] = [(-6, 12)];
const SPX_SCP_INNER_SECTOR: [(i32, i32); 2] = [(2, 2), (-2, 4)];
const SPX_SCP_OUTER_SECTOR: [(i32, i32); 5] = [(7, 2), (4, 5), (0, 8), (-4, 9), (-7, 9)];
const SPX_SAC_SECTOR: [(i32, i32); 1] = [(-5, 5)];
const SPX_DIMEP_CENTRAL_SECTOR: [(i32, i32); 1] = [(0, 2)];
const SPX_DIMEP_OUTER_SECTOR: [(i32, i32); 5] =
    [(6, 2), (3, 5), (0, 7), (-3, 8), (-6, 8)];
const SPX_RB_EXCL_RING14_SECTOR: [(i32, i32); 1] = [(-14, 14)];
const SPX_C1D_EXTRA_DUMMY_SECTOR: [(i32, i32); 11] = [
    (-3, 3),
    (4, 1),
    (-4, 5),
    (1, 4),
    (-1, 5),
    (3, 3),
    (-3, 6),
    (5, 2),
    (-5, 7),
    (2, 5),
    (-2, 7),
];

// - structures section                                                               - //

/// Scorecard provenance & toolchain metadata.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct ScorecardProvenance {
    /// Git commit SHA recorded for the run.
    pub git_sha: String,
    /// SHA-256 digest of the input nuclear-data bundle.
    pub bundle_sha256: String,
    /// Bundle schema version string.
    pub schema_version: String,
    /// Nuclear-data library identifier (e.g. `JEFF-3.3`).
    pub library_id: String,
    /// NJOY version used to process the library.
    pub njoy_version: String,
    /// `OpenMC` version used for reference validation.
    pub openmc_version: String,
    /// Host CPU/GPU hardware description.
    pub host_hardware: String,
    /// Source path or preset name for the core map.
    pub core_map_source: String,
    /// SHA-256 digest of the core-map JSON.
    pub core_map_sha256: String,
}

/// Superphénix Start-Up Part I (`Conf1`/`Conf2`) scorecard metrics.
#[derive(Clone, Debug, PartialEq)]
pub struct SpxStartupResult {
    /// Total assembly count in the core map.
    pub n_assemblies: usize,
    /// Total 3D neutronics mesh cell count.
    pub n_cells_3d: usize,
    /// Number of axial mesh layers.
    pub n_axial: usize,
    /// Total reconstructed fuel and blanket pin count.
    pub n_reconstructed_pins: usize,
    /// Number of pins solved with explicit radial TDMA.
    pub n_explicit_tdma_pins: usize,
    /// Effective multiplication factor for commissioning state `Conf1`.
    pub keff_conf1: f64,
    /// Effective multiplication factor for commissioning state `Conf2`.
    pub keff_conf2: f64,
    /// Forward/adjoint `k_eff` mismatch `[pcm]`.
    pub adjoint_mismatch_pcm: f64,
    /// Full-core vs. 120-degree sector `k_eff` mismatch `[pcm]`.
    pub sector120_mismatch_pcm: f64,
    /// Effective delayed neutron fraction `[pcm]`.
    pub beta_eff_pcm: f64,
    /// Prompt neutron generation time `[s]`.
    pub lambda_gen_s: f64,
    /// Doppler constant `K_D` `[pcm]`.
    pub doppler_kd_pcm: f64,
    /// Whole-core sodium void worth `[pcm]`.
    pub na_void_total_pcm: f64,
    /// Inner-core sodium void worth `[pcm]`.
    pub na_void_ic_pcm: f64,
    /// Total CSD control-rod bank worth `[pcm]`.
    pub csd_total_worth_pcm: f64,
    /// Relative steady-state TH energy-balance error.
    pub th_energy_bal_rel_err: f64,
    /// Radial-blanket coolant mass-flow fraction `[%]`.
    pub rb_flow_frac_pct: f64,
    /// Peak assembly-average fuel temperature `[K]`.
    pub t_fuel_avg_max_k: f64,
    /// Peak fuel centerline temperature `[K]`.
    pub t_fuel_peak_max_k: f64,
    /// Peak inner cladding temperature `[K]`.
    pub t_clad_inner_peak_k: f64,
    /// Peak sodium outlet temperature `[K]`.
    pub t_na_out_max_k: f64,
    /// Pin-power reconstruction conservation error.
    pub pin_recon_cons_err: f64,
    /// Total wall-clock runtime `[s]`.
    pub wall_time_s: f64,
    /// Mesh subdivision label (e.g. `Tri(1)`).
    pub mesh_subdivision: String,
    /// Radial cells per hexagon.
    pub cells_per_hex: usize,
    /// Energy-group count.
    pub n_groups: usize,
    /// Source path or preset name for the core map.
    pub core_map_source: String,
    /// SHA-256 digest of the core-map JSON.
    pub core_map_sha256: String,
}

/// OECD/NEA SFR 365-EFPD burnup benchmark metrics.
#[derive(Clone, Debug, PartialEq)]
pub struct OecdBurnupResult {
    /// Number of depletion steps executed.
    pub n_steps: usize,
    /// Final heavy-metal burnup `[GWd/tHM]`.
    pub final_burnup_gwd_thm: f64,
    /// Beginning-of-cycle `k_eff`.
    pub keff_boc: f64,
    /// End-of-cycle `k_eff`.
    pub keff_eoc: f64,
    /// Reactivity swing across the cycle `[pcm]`.
    pub delta_rho_pcm: f64,
    /// Beginning-of-cycle breeding ratio.
    pub br_boc: f64,
    /// End-of-cycle breeding ratio.
    pub br_eoc: f64,
    /// Relative change in fissile plutonium inventory `[%]`.
    pub fissile_pu_change_pct: f64,
    /// Total wall-clock runtime `[s]`.
    pub wall_time_s: f64,
}

/// Superphénix Part II & Phénix EOL control-rod withdrawal transient metrics.
#[derive(Clone, Debug, PartialEq)]
pub struct CrwTransientResult {
    /// Maximum macro time-step size in the Superphénix NRI case `[ms]`.
    pub spx_nri_max_macro_dt_ms: f64,
    /// Final relative power in the Superphénix NRI case.
    pub spx_nri_final_rel_power: f64,
    /// Peak relative power for Phénix CRW with ACLP flowering enabled.
    pub phenix_crw_aclp_peak_rel_power: f64,
    /// Peak relative power for Phénix CRW without ACLP flowering.
    pub phenix_crw_no_aclp_peak_rel_power: f64,
    /// Sodium outlet temperature rise for Phénix CRW with ACLP `[K]`.
    pub phenix_crw_aclp_dt_out_k: f64,
    /// Sodium outlet temperature rise for Phénix CRW without ACLP `[K]`.
    pub phenix_crw_no_aclp_dt_out_k: f64,
    /// Peak fuel temperature during Phénix CRW `[K]`.
    pub phenix_crw_peak_fuel_k: f64,
    /// Peak inner cladding temperature during Phénix CRW `[K]`.
    pub phenix_crw_peak_clad_inner_k: f64,
    /// Total wall-clock runtime `[s]`.
    pub wall_time_s: f64,
}

/// Complete SFR validation scorecard.
#[derive(Clone, Debug, PartialEq)]
pub struct BenchmarkScorecard {
    /// Provenance and toolchain metadata.
    pub provenance: ScorecardProvenance,
    /// Superphénix startup benchmark metrics.
    pub spx_startup: SpxStartupResult,
    /// OECD/NEA burnup benchmark metrics.
    pub oecd_burnup: OecdBurnupResult,
    /// Control-rod withdrawal transient metrics.
    pub crw_transient: CrwTransientResult,
    /// Combined wall-clock runtime `[s]`.
    pub total_wall_time_s: f64,
}

#[derive(Serialize)]
struct ProvenanceJson<'a> {
    git_sha: &'a str,
    bundle_sha256: &'a str,
    schema_version: &'a str,
    library_id: &'a str,
    njoy_version: &'a str,
    openmc_version: &'a str,
    host_hardware: &'a str,
    core_map_source: &'a str,
    core_map_sha256: &'a str,
}

#[derive(Serialize)]
struct SpxStartupJson<'a> {
    n_assemblies: usize,
    n_cells_3d: usize,
    n_axial: usize,
    n_reconstructed_pins: usize,
    n_explicit_tdma_pins: usize,
    keff_conf1: f64,
    keff_conf2: f64,
    adjoint_mismatch_pcm: f64,
    sector120_mismatch_pcm: f64,
    beta_eff_pcm: f64,
    lambda_gen_s: f64,
    doppler_kd_pcm: f64,
    na_void_total_pcm: f64,
    na_void_ic_pcm: f64,
    csd_total_worth_pcm: f64,
    th_energy_bal_rel_err: f64,
    rb_flow_frac_pct: f64,
    t_fuel_avg_max_k: f64,
    t_fuel_peak_max_k: f64,
    t_clad_inner_peak_k: f64,
    t_na_out_max_k: f64,
    pin_recon_cons_err: f64,
    wall_time_s: f64,
    mesh_subdivision: &'a str,
    cells_per_hex: usize,
    n_groups: usize,
}

#[derive(Serialize)]
struct OecdBurnupJson {
    n_steps: usize,
    final_burnup_gwd_thm: f64,
    keff_boc: f64,
    keff_eoc: f64,
    delta_rho_pcm: f64,
    br_boc: f64,
    br_eoc: f64,
    fissile_pu_change_pct: f64,
    wall_time_s: f64,
}

#[derive(Serialize)]
struct CrwTransientJson {
    spx_nri_max_macro_dt_ms: f64,
    spx_nri_final_rel_power: f64,
    phenix_crw_aclp_peak_rel_power: f64,
    phenix_crw_no_aclp_peak_rel_power: f64,
    phenix_crw_aclp_dt_out_k: f64,
    phenix_crw_no_aclp_dt_out_k: f64,
    phenix_crw_peak_fuel_k: f64,
    phenix_crw_peak_clad_inner_k: f64,
    wall_time_s: f64,
}

#[derive(Serialize)]
struct ScorecardJson<'a> {
    milestone: &'static str,
    provenance: ProvenanceJson<'a>,
    spx_startup: SpxStartupJson<'a>,
    oecd_burnup: OecdBurnupJson,
    crw_transient: CrwTransientJson,
    total_wall_time_s: f64,
}

// - enumerations section                                                             - //

/// Superphénix 919-SA core commissioning configuration preset.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum SpxCorePreset {
    /// Commissioning core (`CMP`).
    Cmp,
    /// Nominal full-power core configuration.
    Nominal,
    /// `C1D` core configuration with extra dummy diluents.
    C1d,
}

impl SpxCorePreset {
    // constructors
    pub(crate) fn parse(tag: &str) -> Result<Self, DataError> {
        match tag.to_ascii_lowercase().as_str() {
            "cmp" => Ok(Self::Cmp),
            "nominal" | "nom" => Ok(Self::Nominal),
            "c1d" => Ok(Self::C1d),
            _ => Err(DataError::InvalidInput(format!(
                "unknown SpxCorePreset '{tag}' (expected cmp | nominal | c1d)"
            ))),
        }
    }

    // functions
    #[must_use]
    pub(crate) const fn as_str(self) -> &'static str {
        match self {
            Self::Cmp => "cmp",
            Self::Nominal => "nominal",
            Self::C1d => "c1d",
        }
    }
}

// - functions section                                                                - //

fn classify_spx_sector_coord(
    fq: i32,
    fr: i32,
    ring: usize,
    preset: SpxCorePreset,
) -> (AssemblyZone, ControlRodBank, usize) {
    if SPX_SCP_INNER_SECTOR.contains(&(fq, fr)) {
        return (AssemblyZone::MainControlRod, ControlRodBank::ScpInner, 7);
    }
    if SPX_SCP_OUTER_SECTOR.contains(&(fq, fr)) {
        return (AssemblyZone::MainControlRod, ControlRodBank::ScpOuter, 7);
    }
    if SPX_SAC_SECTOR.contains(&(fq, fr)) {
        return (AssemblyZone::BackupShutdown, ControlRodBank::Sac, 7);
    }
    if SPX_NEUTRON_GUIDE_SECTOR.contains(&(fq, fr)) {
        return (AssemblyZone::NeutronGuide, ControlRodBank::None, 10);
    }
    if SPX_DIMEP_CENTRAL_SECTOR.contains(&(fq, fr))
        || SPX_DIMEP_OUTER_SECTOR.contains(&(fq, fr))
    {
        if preset == SpxCorePreset::Nominal {
            return (
                AssemblyZone::InnerCoreMox,
                ControlRodBank::None,
                usize::from(ring > 3),
            );
        }
        return (AssemblyZone::SteelDiluent, ControlRodBank::None, 8);
    }
    if ring <= 7
        || (ring == 8 && !SPX_IC_EXCL_RING8_SECTOR.contains(&(fq, fr)))
        || SPX_IC_RING9_SECTOR.contains(&(fq, fr))
    {
        if preset == SpxCorePreset::C1d && SPX_C1D_EXTRA_DUMMY_SECTOR.contains(&(fq, fr))
        {
            return (AssemblyZone::SteelDiluent, ControlRodBank::None, 8);
        }
        return (
            AssemblyZone::InnerCoreMox,
            ControlRodBank::None,
            usize::from(ring > 3),
        );
    }
    if ring <= 10
        || (ring == 11 && !SPX_OC_EXCL_RING11_SECTOR.contains(&(fq, fr)))
        || SPX_OC_RING12_SECTOR.contains(&(fq, fr))
    {
        return (
            AssemblyZone::OuterCoreMox,
            ControlRodBank::None,
            if ring <= 10 { 2 } else { 3 },
        );
    }
    if ring <= 13 || (ring == 14 && !SPX_RB_EXCL_RING14_SECTOR.contains(&(fq, fr))) {
        let orif = if ring <= 12 {
            4
        } else if ring == 13 {
            5
        } else {
            6
        };
        return (AssemblyZone::RadialBlanket, ControlRodBank::None, orif);
    }
    (AssemblyZone::SteelReflector, ControlRodBank::None, 9)
}

/// Builds the canonical 919-assembly Superphénix CMP core map.
///
/// # Examples
///
/// ```
/// let map = atome_sfr_bench::superphenix_919().expect("Superphenix-919 CMP map");
/// let inv = map.validate().expect("valid inventory");
/// assert_eq!(inv.n_total, 919);
/// assert_eq!(inv.n_ic_mox, 190);
/// assert_eq!(inv.n_oc_mox, 168);
/// assert_eq!(inv.n_rb, 225);
/// assert_eq!(inv.total_fuel_and_blanket_pins(), 117_493);
/// ```
///
/// # Errors
/// Returns [`DataError`] if core-map construction or inventory validation fails.
pub fn superphenix_919() -> Result<CoreMap, DataError> {
    superphenix_919_preset(SpxCorePreset::Cmp)
}

/// Builds the canonical 919-assembly Superphénix core map for `preset`.
pub(crate) fn superphenix_919_preset(
    preset: SpxCorePreset,
) -> Result<CoreMap, DataError> {
    let outer_ring = 17_usize;
    let n_i32 = i32::try_from(outer_ring)
        .map_err(|_| DataError::InvalidInput("outer_ring overflow".to_string()))?;
    let mut assemblies = Vec::with_capacity(hex_patch_count(outer_ring));
    for q in -n_i32..=n_i32 {
        let r1 = (-n_i32).max(-q - n_i32);
        let r2 = n_i32.min(-q + n_i32);
        for r in r1..=r2 {
            let ring = hex_ring_of(q, r);
            let (fq, fr) = canonical_sector120_coord(q, r).ok_or_else(|| {
                DataError::InvalidInput(format!("coordinate ({q}, {r}) outside C23"))
            })?;
            let (zone, cr_bank, orifice_zone) =
                classify_spx_sector_coord(fq, fr, ring, preset);
            assemblies.push(AssemblyEntry {
                index: assemblies.len(),
                q,
                r,
                ring,
                zone,
                region_id: zone.default_region_id().to_string(),
                orifice_zone,
                cr_bank,
                n_pins: zone.default_pin_count(),
            });
        }
    }
    let name = match preset {
        SpxCorePreset::Cmp => "Superphenix-919-CMP",
        SpxCorePreset::Nominal => "Superphenix-919-Nominal",
        SpxCorePreset::C1d => "Superphenix-919-C1D",
    };
    let map = CoreMap {
        name: name.to_string(),
        outer_ring,
        pitch_cold_cm: 17.90,
        sector_120: false,
        assemblies,
    };
    let inv = map.validate()?;
    let (exp_ic, exp_oc, exp_dimep, exp_pins) = match preset {
        SpxCorePreset::Cmp => (190, 168, 18, 117_493),
        SpxCorePreset::Nominal => (208, 168, 0, 122_371),
        SpxCorePreset::C1d => (157, 168, 51, 108_550),
    };
    if inv.n_total != 919
        || inv.n_ic_mox != exp_ic
        || inv.n_oc_mox != exp_oc
        || inv.n_rb != 225
        || inv.n_scp != 21
        || inv.n_scp_inner != 6
        || inv.n_scp_outer != 15
        || inv.n_sac != 3
        || inv.n_dimep != exp_dimep
        || inv.n_neutron_guide != 3
        || inv.n_refl != 291
        || inv.total_fuel_and_blanket_pins() != exp_pins
    {
        return Err(DataError::InvalidCoreMap(format!(
            "canonical Superphenix-919 ({}) inventory mismatch: {inv:?}",
            preset.as_str()
        )));
    }
    Ok(map)
}

/// Builds the Superphénix 5-zone axial layer stack (`200.0 cm` total).
#[must_use]
pub(crate) fn build_superphenix_axial_z_edges(
    nz_plenum_bot: usize,
    nz_lb: usize,
    nz_active: usize,
    nz_ub: usize,
    nz_plenum_top: usize,
) -> (Vec<f64>, Vec<AxialZoneKind>) {
    let segs = [
        (nz_plenum_bot.max(1), 20.0_f64, AxialZoneKind::LowerPlenum),
        (nz_lb.max(1), 30.0_f64, AxialZoneKind::LowerBlanket),
        (nz_active.max(1), 100.0_f64, AxialZoneKind::ActiveCore),
        (nz_ub.max(1), 30.0_f64, AxialZoneKind::UpperBlanket),
        (nz_plenum_top.max(1), 20.0_f64, AxialZoneKind::UpperPlenum),
    ];
    atome_data::build_sfr_axial_z_edges(&segs)
}

/// Default 11-zone Superphénix inlet orifice loss coefficient `K_orif`.
#[must_use]
pub(crate) const fn spx_orifice_loss_k(orifice_zone: usize) -> f64 {
    match orifice_zone {
        0 => 10.0,
        1 => 16.5,
        2 => 13.5,
        3 => 38.0,
        4 => 280.0,
        5 => 660.0,
        6 => 3_400.0,
        7 => 1_800.0,
        8 => 3_000.0,
        10 => 3_500.0,
        _ => 7_500.0,
    }
}

/// Default 11-zone Superphénix [`OrificeSchedule`].
///
/// # Errors
/// Returns [`ThError::InvalidInput`] if any loss coefficient is invalid.
pub(crate) fn superphenix_orifice_schedule() -> Result<OrificeSchedule, ThError> {
    OrificeSchedule::try_new(
        vec![
            10.0, 16.5, 13.5, 38.0, 280.0, 660.0, 3_400.0, 1_800.0, 3_000.0, 7_500.0,
            3_500.0,
        ],
        7_500.0,
    )
}

/// Default Superphénix [`CoreZoneChannelMap`].
#[must_use]
pub(crate) fn superphenix_zone_channel_map(
    n_fuel: usize,
    n_clad: usize,
) -> CoreZoneChannelMap {
    let fissile_b = BundleGeometry::hex_271_pin_fissile();
    let blanket_b = BundleGeometry::hex_91_pin_blanket();
    let mox_mesh = PinGeometry::sfr_mox_pin(n_fuel, n_clad);
    let rb_mesh = PinGeometry::sfr_blanket_pin(n_fuel, n_clad);
    CoreZoneChannelMap {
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
                pu_frac_y: 0.19,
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
    }
}

/// Builds single-SA-per-channel TH descriptors for a Superphénix core map.
pub(crate) fn build_spx_core_channels(
    map: &CoreMap,
    dz_m: &[f64],
    n_fuel: usize,
    n_clad: usize,
    boiling_margin_k: f64,
    cfg: ThModelConfig,
) -> Result<MultiChannelThModel, ThError> {
    let orifice = superphenix_orifice_schedule()?;
    let zones = superphenix_zone_channel_map(n_fuel, n_clad);
    build_core_channels(map, dz_m, &orifice, &zones, boiling_margin_k, cfg)
}

/// Serializes the validation [`BenchmarkScorecard`] to JSON.
pub(crate) fn write_scorecard_json(
    path: &Path,
    card: &BenchmarkScorecard,
) -> Result<(), IoError> {
    if let Some(parent) = path.parent().filter(|p| !p.as_os_str().is_empty()) {
        fs::create_dir_all(parent)?;
    }
    let s = &card.spx_startup;
    let o = &card.oecd_burnup;
    let c = &card.crw_transient;
    let dto = ScorecardJson {
        milestone: "M7a-Tier1-v1.5",
        provenance: ProvenanceJson {
            git_sha: &card.provenance.git_sha,
            bundle_sha256: &card.provenance.bundle_sha256,
            schema_version: &card.provenance.schema_version,
            library_id: &card.provenance.library_id,
            njoy_version: &card.provenance.njoy_version,
            openmc_version: &card.provenance.openmc_version,
            host_hardware: &card.provenance.host_hardware,
            core_map_source: &card.provenance.core_map_source,
            core_map_sha256: &card.provenance.core_map_sha256,
        },
        spx_startup: SpxStartupJson {
            n_assemblies: s.n_assemblies,
            n_cells_3d: s.n_cells_3d,
            n_axial: s.n_axial,
            n_reconstructed_pins: s.n_reconstructed_pins,
            n_explicit_tdma_pins: s.n_explicit_tdma_pins,
            keff_conf1: s.keff_conf1,
            keff_conf2: s.keff_conf2,
            adjoint_mismatch_pcm: s.adjoint_mismatch_pcm,
            sector120_mismatch_pcm: s.sector120_mismatch_pcm,
            beta_eff_pcm: s.beta_eff_pcm,
            lambda_gen_s: s.lambda_gen_s,
            doppler_kd_pcm: s.doppler_kd_pcm,
            na_void_total_pcm: s.na_void_total_pcm,
            na_void_ic_pcm: s.na_void_ic_pcm,
            csd_total_worth_pcm: s.csd_total_worth_pcm,
            th_energy_bal_rel_err: s.th_energy_bal_rel_err,
            rb_flow_frac_pct: s.rb_flow_frac_pct,
            t_fuel_avg_max_k: s.t_fuel_avg_max_k,
            t_fuel_peak_max_k: s.t_fuel_peak_max_k,
            t_clad_inner_peak_k: s.t_clad_inner_peak_k,
            t_na_out_max_k: s.t_na_out_max_k,
            pin_recon_cons_err: s.pin_recon_cons_err,
            wall_time_s: s.wall_time_s,
            mesh_subdivision: &s.mesh_subdivision,
            cells_per_hex: s.cells_per_hex,
            n_groups: s.n_groups,
        },
        oecd_burnup: OecdBurnupJson {
            n_steps: o.n_steps,
            final_burnup_gwd_thm: o.final_burnup_gwd_thm,
            keff_boc: o.keff_boc,
            keff_eoc: o.keff_eoc,
            delta_rho_pcm: o.delta_rho_pcm,
            br_boc: o.br_boc,
            br_eoc: o.br_eoc,
            fissile_pu_change_pct: o.fissile_pu_change_pct,
            wall_time_s: o.wall_time_s,
        },
        crw_transient: CrwTransientJson {
            spx_nri_max_macro_dt_ms: c.spx_nri_max_macro_dt_ms,
            spx_nri_final_rel_power: c.spx_nri_final_rel_power,
            phenix_crw_aclp_peak_rel_power: c.phenix_crw_aclp_peak_rel_power,
            phenix_crw_no_aclp_peak_rel_power: c.phenix_crw_no_aclp_peak_rel_power,
            phenix_crw_aclp_dt_out_k: c.phenix_crw_aclp_dt_out_k,
            phenix_crw_no_aclp_dt_out_k: c.phenix_crw_no_aclp_dt_out_k,
            phenix_crw_peak_fuel_k: c.phenix_crw_peak_fuel_k,
            phenix_crw_peak_clad_inner_k: c.phenix_crw_peak_clad_inner_k,
            wall_time_s: c.wall_time_s,
        },
        total_wall_time_s: card.total_wall_time_s,
    };
    let json = serde_json::to_string_pretty(&dto)?;
    fs::write(path, format!("{json}\n"))?;
    Ok(())
}
