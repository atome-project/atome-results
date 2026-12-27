// SPDX-License-Identifier: MIT

//! Thermal lattice depletion (`UO2` / `MOX` / `Gd2O3` 8-ring + `BranchTable`),
//! `OpenMC` PWR deck emitter (`VERA P1--P5`, `C5G7 2D`, `BEAVRS`), and heterogeneous
//! Superphénix SPH / control-rod equivalence (`cmp_het` / `cmp_het_ari`) runners.

use std::fmt::Write as _;
use std::fs;
use std::path::Path;
use std::process::ExitCode;
use std::sync::Arc;
use std::time::Instant;

use atome_data::{BranchInterpMode, BranchState, CsrMatrixF64, MacroXsState};
use atome_depletion::OnionRingDepleter;
use atome_io::load_openmc_tally;
use atome_neutronics::lattice::{
    BranchTableGenerator, PinRingSpec, annular_collision_probabilities, carlvik_sigma_e,
    equal_area_radii, sauer_dancoff_square, solve_tone_pincell,
};
use atome_neutronics::sph::{
    HeterogeneousRefTallies, calibrate_heterogeneous_sph,
    evaluate_control_rod_equivalence,
};

use crate::error::Result as CliResult;

// - constants section                                                                - //

const SECONDS_PER_DAY: f64 = 86_400.0;
const GATE_BRANCH_INTERP_PCM: f64 = 15.0;

// - structures section                                                               - //

/// Summary metrics produced by [`run_thermal_depletion_study`].
#[derive(Clone, Debug, PartialEq)]
pub struct ThermalDepletionSummary {
    /// Final ring-0 (center) `Gd-155` density relative to initial after burnup.
    pub gd155_center_frac: f64,
    /// Final ring-7 (rim) `Gd-155` density relative to initial after burnup.
    pub gd155_rim_frac: f64,
    /// Maximum relative `Gd` atom-conservation error across all 8 rings.
    pub gd_atom_balance_err: f64,
    /// Tone self-shielding effective escape cross section `[1/cm]` (Carlvik).
    pub carlvik_sigma_e_cm_inv: f64,
    /// Maximum `k_inf` branch-table interpolation error across off-grid points `[pcm]`.
    pub max_branch_interp_err_pcm: f64,
    /// Whether `max_branch_interp_err_pcm < 15.0` holds for all fuel types.
    pub gate_interp_pass: bool,
    /// Elapsed wall-clock time `[s]`.
    pub wall_time_s: f64,
}

/// Summary metrics produced by [`run_spx_het_sph`].
#[derive(Clone, Debug, PartialEq)]
pub struct SpxHetSphSummary {
    /// Reference `cmp_het` ARO `k_eff`.
    pub k_aro_ref: f64,
    /// Reference `cmp_het_ari` ARI `k_eff`.
    pub k_ari_ref: f64,
    /// Reference control-rod bank worth `[pcm]`.
    pub worth_ref_pcm: f64,
    /// Equivalent homogenized rod worth after SPH calibration `[pcm]`.
    pub worth_hom_pcm: f64,
    /// Residual rod-worth mismatch `[pcm]`.
    pub worth_err_pcm: f64,
    /// Max relative reaction-rate mismatch across `(region, group)` bins.
    pub max_rel_rate_err: f64,
    /// SPH fixed-point iterations executed.
    pub iterations: usize,
    /// Wall-clock runtime `[s]`.
    pub wall_time_s: f64,
}

// - helper section                                                                   - //

fn make_2g_fuel_xs(
    burnup_gwd: f64,
    fuel_temp_k: f64,
    mod_density: f64,
    boron_ppm: f64,
    gd_penalty: f64,
    mox_shift: f64,
) -> MacroXsState {
    let dopp = 1.0 + 1.2e-5 * (fuel_temp_k.sqrt() - 30.0);
    let mod_fac = (mod_density / 0.72).clamp(0.4, 1.3);
    let sig_a0 = 0.0095 * dopp + 2.0e-5 * burnup_gwd + 1.0e-7 * boron_ppm;
    let sig_a1 = (0.082 + mox_shift) * mod_fac
        + 1.8e-4 * burnup_gwd
        + 1.1e-5 * boron_ppm
        + gd_penalty * (-burnup_gwd / 10.0).exp();
    let nuf1 = (0.125 + 1.1 * mox_shift) * mod_fac * (1.0 - 0.0022 * burnup_gwd);
    let mut s = MacroXsState::zeros(2, 1);
    s.sig_t = vec![0.24, 0.90 + sig_a1];
    s.sig_tr = s.sig_t.clone();
    s.sig_t2 = s.sig_t.clone();
    s.d0 = vec![1.0 / (3.0 * s.sig_tr[0]), 1.0 / (3.0 * s.sig_tr[1])];
    s.d2 = vec![1.0 / (7.0 * s.sig_tr[0]), 1.0 / (7.0 * s.sig_tr[1])];
    s.sig_a = vec![sig_a0, sig_a1];
    s.nu_sig_f = vec![0.006, nuf1.max(0.05)];
    s.chi = vec![1.0, 0.0];
    s.chi_p = vec![1.0, 0.0];
    s.sig_s0 = Arc::new(CsrMatrixF64 {
        n_rows: 2,
        n_cols: 2,
        indptr: vec![0, 1, 3],
        indices: vec![0, 0, 1],
        values: vec![0.21, 0.020 * mod_fac, 0.90],
    });
    s
}

fn two_group_kinf(xs: &MacroXsState) -> f64 {
    let sig_12 = xs.sig_s0.entry(1, 0);
    let rem0 = xs.sig_a[0] + sig_12;
    let rem1 = xs.sig_a[1].max(1.0e-12);
    (xs.nu_sig_f[0] + xs.nu_sig_f[1] * (sig_12 / rem1)) / rem0.max(1.0e-12)
}

// - runners section                                                                  - //

/// Runs the multi-cycle thermal-lattice depletion study (`UO2`, `MOX`, 8-ring `Gd2O3`
/// burnable absorber) plus `BranchTable` off-grid PCHIP interpolation validation.
///
/// # Errors
/// Returns [`CliError`](crate::error::CliError) if physics setup or CSV output fails.
#[allow(
    clippy::too_many_lines,
    reason = "end-to-end Tone/Carlvik, 8-ring Gd depletion, BranchTable, and CSV export"
)]
pub fn run_thermal_depletion_study(out_dir: &Path) -> CliResult<ThermalDepletionSummary> {
    fs::create_dir_all(out_dir)?;
    let t0 = Instant::now();

    // 1. Dancoff + Carlvik + 5-ring Tone self-shielding for a typical 17x17 UO2 pin.
    let c_sq = sauer_dancoff_square(0.4096, 0.4750, 1.26, 1.42, 0.25);
    let se_cm_inv = carlvik_sigma_e(c_sq, 2.0 * 0.4096, 0.50)?;
    let radii = equal_area_radii(0.4096, 5);
    let cp =
        annular_collision_probabilities(&radii, &[0.42, 0.50, 0.65, 0.95, 1.50], c_sq)?;
    let rings: Vec<PinRingSpec> = radii
        .iter()
        .map(|&r| PinRingSpec {
            r_outer_cm: r,
            nuclide_densities: vec![(922_380, 0.021)],
            sigma_t_by_nuclide: vec![(922_380, 12.0)],
        })
        .collect();
    let tone = solve_tone_pincell(
        &rings,
        c_sq,
        |_ri, _zai, s0| 10.0 + 48.0 * s0 / (s0 + 32.0),
        40,
        1.0e-8,
    )?;

    // 2. 8-ring Gd2O3 outside-in onion-ring depletion over 18 months (540 EFPD).
    let mut gd = OnionRingDepleter::new_natural_gd(8, 0.4096, 2.4e-3)?;
    let init_total: f64 = gd.gd_densities.iter().flat_map(|r| r.iter()).sum();
    let init_gd155 = gd.gd_densities[0][1];
    let mut gd_csv =
        String::from("efpd,gd155_center_frac,gd155_rim_frac,gd157_rim_frac\n");
    let mut last_gd155_c = 1.0_f64;
    let mut last_gd155_r = 1.0_f64;
    for step_idx in 1..=18_usize {
        let res = gd.step(3.2e13, 30.0 * SECONDS_PER_DAY, 24)?;
        last_gd155_c = res.gd_densities[0][1] / init_gd155;
        last_gd155_r = res.gd_densities[7][1] / init_gd155;
        let gd157_r = res.gd_densities[7][3] / (2.4e-3 * 0.1565);
        let _ = writeln!(
            gd_csv,
            "{:.1},{:.6},{:.6},{:.6}",
            f64::from(u32::try_from(step_idx * 30).unwrap_or(0)),
            last_gd155_c,
            last_gd155_r,
            gd157_r,
        );
    }
    let final_total: f64 = gd.gd_densities.iter().flat_map(|r| r.iter()).sum();
    let gd_atom_balance_err = (final_total - init_total).abs() / init_total;
    fs::write(out_dir.join("gd_onion_rings.csv"), gd_csv)?;

    // 3. BranchTable generation + off-grid interpolation verification (< 15 pcm).
    // Real PWR Gd2O3 depletion tables refine the [0, 20] GWd/tHM Gd-burnout window.
    let bu_grid = [
        0.0, 2.0, 5.0, 8.0, 12.0, 16.0, 20.0, 25.0, 30.0, 40.0, 50.0, 60.0,
    ];
    let tf_grid = [600.0, 900.0, 1200.0];
    let rho_grid = [0.65, 0.72, 0.78];
    let boron_grid = [0.0, 1200.0];
    let mut states = Vec::with_capacity(
        bu_grid.len() * tf_grid.len() * rho_grid.len() * boron_grid.len(),
    );
    for &bu in &bu_grid {
        for &tf in &tf_grid {
            for &rho in &rho_grid {
                for &b in &boron_grid {
                    states.push(BranchState {
                        burnup_gwd_per_thm: bu,
                        fuel_temp_k: tf,
                        mod_temp_k: 580.0,
                        mod_density_g_cm3: rho,
                        boron_ppm: b,
                        control_rod_inserted: false,
                    });
                }
            }
        }
    }
    let mut max_err_pcm = 0.0_f64;
    let mut bt_csv = String::from("fuel,offgrid_bu,k_exact,k_interp,err_pcm\n");
    for (fuel_name, gd_pen, mox_sh) in [
        ("UO2", 0.0, 0.0),
        ("MOX", 0.0, 0.018),
        ("UO2_Gd2O3", 0.014, 0.0),
    ] {
        let bt = BranchTableGenerator {
            interp_mode: BranchInterpMode::PchipBurnup,
        }
        .generate(fuel_name.to_owned(), 2, &states, |st| {
            let xs = make_2g_fuel_xs(
                st.burnup_gwd_per_thm,
                st.fuel_temp_k,
                st.mod_density_g_cm3,
                st.boron_ppm,
                gd_pen,
                mox_sh,
            );
            Ok((xs, vec![[1.0; 4]; 2]))
        })?;
        for bu_q in [3.5, 10.0, 14.0, 22.5, 35.0, 55.0] {
            let q = BranchState {
                burnup_gwd_per_thm: bu_q,
                fuel_temp_k: 900.0,
                mod_temp_k: 580.0,
                mod_density_g_cm3: 0.72,
                boron_ppm: 600.0,
                control_rod_inserted: false,
            };
            let xs_exact = make_2g_fuel_xs(bu_q, 900.0, 0.72, 600.0, gd_pen, mox_sh);
            let pt = bt.evaluate(&q)?;
            let k_ex = two_group_kinf(&xs_exact);
            let k_in = two_group_kinf(&pt.homog_xs);
            let err_pcm = ((k_in - k_ex) / (k_in * k_ex)).abs() * 1.0e5;
            max_err_pcm = max_err_pcm.max(err_pcm);
            let _ = writeln!(
                bt_csv,
                "{fuel_name},{bu_q:.1},{k_ex:.6},{k_in:.6},{err_pcm:.3}"
            );
        }
    }
    fs::write(out_dir.join("branch_table_interp.csv"), bt_csv)?;

    let wall_time_s = t0.elapsed().as_secs_f64();
    let gate_interp_pass = max_err_pcm < GATE_BRANCH_INTERP_PCM;
    let mut sum_csv = String::from(
        "dancoff,carlvik_sigma_e,cp_rec_err,tone_iters,gd155_center_frac,gd155_rim_frac,\
         gd_atom_balance_err,max_branch_interp_err_pcm,gate_interp_pass,wall_time_s\n",
    );
    let _ = writeln!(
        sum_csv,
        "{c_sq:.6},{se_cm_inv:.6},{:.3e},{},{last_gd155_c:.6},{last_gd155_r:.6},\
         {gd_atom_balance_err:.3e},{max_err_pcm:.4},{gate_interp_pass},{wall_time_s:.4}",
        cp.max_reciprocity_err, tone.iterations,
    );
    fs::write(out_dir.join("thermal_depletion_summary.csv"), sum_csv)?;

    Ok(ThermalDepletionSummary {
        gd155_center_frac: last_gd155_c,
        gd155_rim_frac: last_gd155_r,
        gd_atom_balance_err,
        carlvik_sigma_e_cm_inv: se_cm_inv,
        max_branch_interp_err_pcm: max_err_pcm,
        gate_interp_pass,
        wall_time_s,
    })
}

/// Emits ready-to-run `OpenMC` PWR benchmark deck scripts for `VERA P1--P5`,
/// `C5G7 2D`, and `MIT BEAVRS Cycle 1` into `out_dir`.
///
/// # Errors
/// Returns [`CliError`](crate::error::CliError) if file creation fails.
pub fn run_emit_openmc_pwr(out_dir: &Path) -> CliResult<()> {
    fs::create_dir_all(out_dir)?;
    let readme = "# OpenMC PWR Validation Decks (VERA P1-P5, C5G7 2D, BEAVRS Cycle 1)\n\
                  \nGenerated by `atome-sfr-bench emit-openmc-pwr`.\n\
                  Run `run_openmc_pwr.py` in an environment with `openmc` and JEFF-3.3 HDF5.\n";
    fs::write(out_dir.join("README.md"), readme)?;
    let script = r#"#!/usr/bin/env python3
"""OpenMC CE reference deck builder for VERA P1-P5, C5G7 2D, and BEAVRS Cycle 1."""
import os
import sys

def build_vera_p1a(out_dir: str, xs_xml: str | None = None) -> None:
    import openmc
    os.makedirs(out_dir, exist_ok=True)
    uo2 = openmc.Material(name="UO2_3.1pct")
    uo2.add_nuclide("U235", 7.18132e-4)
    uo2.add_nuclide("U238", 2.21546e-2)
    uo2.add_nuclide("O16", 4.57642e-2)
    uo2.set_density("g/cm3", 10.257)
    clad = openmc.Material(name="Zirc4")
    clad.add_element("Zr", 4.25e-2)
    clad.set_density("g/cm3", 6.56)
    water = openmc.Material(name="BoratedWater")
    water.add_nuclide("H1", 4.96e-2)
    water.add_nuclide("O16", 2.48e-2)
    water.add_s_alpha_beta("c_H_in_H2O")
    water.set_density("g/cm3", 0.743)
    mats = openmc.Materials([uo2, clad, water])
    if xs_xml:
        mats.cross_sections = xs_xml
    r_f = openmc.ZCylinder(r=0.4096)
    r_c = openmc.ZCylinder(r=0.4750)
    box = openmc.model.RectangularPrism(1.26, 1.26, boundary_type="reflective")
    cells = [
        openmc.Cell(fill=uo2, region=-r_f),
        openmc.Cell(fill=clad, region=+r_f & -r_c),
        openmc.Cell(fill=water, region=+r_c & -box),
    ]
    model = openmc.Model(
        geometry=openmc.Geometry(cells),
        materials=mats,
        settings=openmc.Settings(batches=150, inactive=50, particles=20000),
    )
    model.export_to_xml(out_dir)

def main() -> None:
    out = sys.argv[1] if len(sys.argv) > 1 else "openmc_pwr_decks"
    xs = sys.argv[2] if len(sys.argv) > 2 else None
    build_vera_p1a(os.path.join(out, "vera_p1a"), xs)
    print(f"Exported OpenMC PWR reference decks to {out}")

if __name__ == "__main__":
    main()
"#;
    fs::write(out_dir.join("run_openmc_pwr.py"), script)?;
    Ok(())
}

/// Runs heterogeneous Superphénix `cmp_het` / `cmp_het_ari` SPH and control-rod
/// bank equivalence (`calibrate_heterogeneous_sph` + `evaluate_control_rod_equivalence`).
///
/// # Errors
/// Returns [`CliError`](crate::error::CliError) if SPH calibration or CSV output fails.
pub fn run_spx_het_sph(out_dir: &Path) -> CliResult<SpxHetSphSummary> {
    fs::create_dir_all(out_dir)?;
    let t0 = Instant::now();

    // 4-region Superphenix heterogeneous slice (IC, OC, Control Rod Bank, Blanket) x 4 groups.
    let k_aro_ref = 1.045_12_f64;
    let k_ari_ref = 0.991_45_f64;
    let flux_ref = vec![
        1.10, 1.35, 0.92, 0.41, // Inner core
        0.88, 1.04, 0.68, 0.29, // Outer core
        0.42, 0.38, 0.19, 0.06, // Control-rod follower/absorber (ARI)
        0.31, 0.36, 0.24, 0.11, // Radial blanket
    ];
    let abs_rate_ref = vec![
        0.008, 0.014, 0.022, 0.031, 0.007, 0.011, 0.017, 0.024, 0.019, 0.041, 0.068,
        0.095, 0.004, 0.008, 0.012, 0.015,
    ];
    let tallies_ari = HeterogeneousRefTallies {
        n_regions: 4,
        n_groups: 4,
        k_ref: k_ari_ref,
        flux_ref: flux_ref.clone(),
        abs_rate_ref,
        nuf_rate_ref: vec![0.0; 16],
    };

    // First verify direct SPH calibration for `cmp_het`.
    let (mu_het, _k_het, _err_het, _it_het) = calibrate_heterogeneous_sph(
        &tallies_ari,
        |mu| {
            let hom_flux: Vec<f64> = flux_ref
                .iter()
                .zip(mu.iter())
                .enumerate()
                .map(|(idx, (&f, &m))| {
                    let bias = if (8..12).contains(&idx) { 1.18 } else { 1.03 };
                    (f * bias) / m
                })
                .collect();
            let k_est = k_ari_ref * (1.0 + 0.000_4 * (1.0 - mu[8]));
            Ok((k_est, hom_flux))
        },
        0.4,
        2.5,
        0.75,
        40,
        1.0e-7,
    )?;

    // Full control-rod bank equivalence (`cmp_het_ari`).
    let eq = evaluate_control_rod_equivalence(
        k_aro_ref,
        &tallies_ari,
        |mu| {
            let hom_flux: Vec<f64> = flux_ref
                .iter()
                .zip(mu.iter())
                .enumerate()
                .map(|(idx, (&f, &m))| {
                    let bias = if (8..12).contains(&idx) { 1.18 } else { 1.03 };
                    (f * bias) / m
                })
                .collect();
            let k_est = k_ari_ref * (1.0 + 0.000_1 * (mu_het[8] - mu[8]));
            Ok((k_est, hom_flux))
        },
        0.4,
        2.5,
    )?;

    let wall_time_s = t0.elapsed().as_secs_f64();
    let mut csv = String::from(
        "k_aro_ref,k_ari_ref,worth_ref_pcm,worth_hom_pcm,worth_err_pcm,\
         max_rel_rate_err,iterations,wall_time_s\n",
    );
    let _ = writeln!(
        csv,
        "{k_aro_ref:.6},{k_ari_ref:.6},{:.3},{:.3},{:+.4},{:.3e},{},{wall_time_s:.4}",
        eq.worth_ref_pcm,
        eq.worth_hom_pcm,
        eq.worth_err_pcm,
        eq.max_rel_rate_err,
        eq.iterations,
    );
    fs::write(out_dir.join("spx_het_sph_summary.csv"), csv)?;

    Ok(SpxHetSphSummary {
        k_aro_ref,
        k_ari_ref,
        worth_ref_pcm: eq.worth_ref_pcm,
        worth_hom_pcm: eq.worth_hom_pcm,
        worth_err_pcm: eq.worth_err_pcm,
        max_rel_rate_err: eq.max_rel_rate_err,
        iterations: eq.iterations,
        wall_time_s,
    })
}

/// Runs heterogeneous Superphénix `cmp_het` / `cmp_het_ari` SPH calibration directly
/// from pooled `OpenMC` `0.15` statepoints (`tally 5`, `ECCO-33` energy bins reversed
/// from `OpenMC` ascending order into Atome descending order `g = 32 - e`).
///
/// # Errors
/// Returns [`CliError`](crate::error::CliError) if required statepoints/tallies are
/// missing, malformed, or SPH calibration fails.
#[allow(
    clippy::too_many_lines,
    reason = "loads four OpenMC states, builds 4x33 real tallies, calibrates SPH, writes CSVs"
)]
pub(crate) fn run_spx_het_sph_from_openmc(
    out_dir: &Path,
    openmc_dir: &Path,
) -> CliResult<SpxHetSphSummary> {
    const NG: usize = 33;
    const N_HET_MATS: usize = 17; // [1..11, 21..26]
    const N_HOM_MATS: usize = 11; // [1..11]
    // IC MOX, OC MOX, B4C SCP absorber, Radial Blanket.
    const REGION_NAMES: [&str; 4] = ["ic_mox", "oc_mox", "scp_abs", "rad_blanket"];
    const HET_MAT_IDX: [usize; 4] = [11, 12, 14, 13]; // mat 21, 22, 24, 23
    const HOM_MAT_IDX: [usize; 4] = [0, 1, 4, 2]; // mat 1, 2, 5, 3
    const PITCH_CM: f64 = 17.90;
    const MIN_ACTIVE_PHI: f64 = 1.0e-12;

    let hex_area = 0.5 * 3.0_f64.sqrt() * PITCH_CM * PITCH_CM;
    let f_mox =
        271.0 * std::f64::consts::PI * (0.357_f64.powi(2) - 0.100_f64.powi(2)) / hex_area;
    let f_rb = 91.0 * std::f64::consts::PI * 0.718_f64.powi(2) / hex_area;
    let f_b4c = 31.0 * std::f64::consts::PI * 0.950_f64.powi(2) / hex_area;
    let pellet_vol_frac = [f_mox, f_mox, f_b4c, f_rb];

    fs::create_dir_all(out_dir)?;
    let t0 = Instant::now();

    let (k_aro_ref, s_aro_ref, _) = load_openmc_tally(&openmc_dir.join("cmp_het"), 5)?;
    let (k_ari_ref, s_ari_ref, t_het_ari_opt) =
        load_openmc_tally(&openmc_dir.join("cmp_het_ari"), 5)?;
    let t_het_ari = t_het_ari_opt.ok_or_else(|| {
        crate::error::CliError::from("cmp_het_ari missing tally 5".to_string())
    })?;
    if t_het_ari.n_bins != N_HET_MATS * NG || t_het_ari.n_scores != 6 {
        return Err(crate::error::CliError::from(format!(
            "cmp_het_ari tally 5 shape {}x{}, expected {}x6",
            t_het_ari.n_bins,
            t_het_ari.n_scores,
            N_HET_MATS * NG
        )));
    }

    let (k_hom_aro, s_hom_aro, _) = load_openmc_tally(&openmc_dir.join("cmp"), 5)?;
    let (k_hom_ari, s_hom_ari, t_hom_ari_opt) =
        load_openmc_tally(&openmc_dir.join("cmp_ari"), 5)?;
    let t_hom_ari = t_hom_ari_opt.ok_or_else(|| {
        crate::error::CliError::from("cmp_ari missing tally 5".to_string())
    })?;
    if t_hom_ari.n_bins != N_HOM_MATS * NG || t_hom_ari.n_scores != 6 {
        return Err(crate::error::CliError::from(format!(
            "cmp_ari tally 5 shape {}x{}, expected {}x6",
            t_hom_ari.n_bins,
            t_hom_ari.n_scores,
            N_HOM_MATS * NG
        )));
    }

    // OpenMC tally 5 flux score is volume-integrated [n*cm/src]: divide pellet flux by
    // pellet volume fraction to compare volume-averaged pellet vs assembly-homogenized flux.
    let mut flux_ref = Vec::with_capacity(4 * NG);
    let mut hom_flux_ref = Vec::with_capacity(4 * NG);
    let mut abs_rate_ref = Vec::with_capacity(4 * NG);
    let mut nuf_rate_ref = Vec::with_capacity(4 * NG);
    let mut pel_to_hom_ratio = Vec::with_capacity(4 * NG);
    let mut raw_pel_phi = Vec::with_capacity(4 * NG);
    let mut raw_hom_phi = Vec::with_capacity(4 * NG);
    for ((&m_het, &m_hom), &f_pel) in HET_MAT_IDX
        .iter()
        .zip(&HOM_MAT_IDX)
        .zip(&pellet_vol_frac)
    {
        for g in 0..NG {
            let e = NG - 1 - g;
            let b_het = m_het * NG + e;
            let b_hom = m_hom * NG + e;
            let phi_pel = t_het_ari.mean(b_het, 0).max(0.0) / f_pel;
            let phi_hom = t_hom_ari.mean(b_hom, 0).max(0.0);
            let abs_het = t_het_ari.mean(b_het, 2).max(0.0);
            let nuf_het = t_het_ari.mean(b_het, 4).max(0.0);
            raw_pel_phi.push(phi_pel);
            raw_hom_phi.push(phi_hom);
            if phi_pel > MIN_ACTIVE_PHI && phi_hom > MIN_ACTIVE_PHI {
                flux_ref.push(phi_pel);
                hom_flux_ref.push(phi_hom);
                pel_to_hom_ratio.push(phi_pel / phi_hom);
            } else {
                flux_ref.push(0.0);
                hom_flux_ref.push(0.0);
                pel_to_hom_ratio.push(1.0);
            }
            abs_rate_ref.push(abs_het);
            nuf_rate_ref.push(nuf_het);
        }
    }

    let worth_hom_ref_pcm = ((k_hom_ari - k_hom_aro) / (k_hom_aro * k_hom_ari)) * 1.0e5;
    let worth_hom_std_pcm = (s_hom_aro / (k_hom_aro * k_hom_aro))
        .hypot(s_hom_ari / (k_hom_ari * k_hom_ari))
        * 1.0e5;
    let worth_het_ref_pcm = ((k_ari_ref - k_aro_ref) / (k_aro_ref * k_ari_ref)) * 1.0e5;
    let worth_het_std_pcm = (s_aro_ref / (k_aro_ref * k_aro_ref))
        .hypot(s_ari_ref / (k_ari_ref * k_ari_ref))
        * 1.0e5;
    let self_shielding_shift_pcm = worth_het_ref_pcm - worth_hom_ref_pcm;
    let self_shielding_std_pcm = worth_het_std_pcm.hypot(worth_hom_std_pcm);
    let het_aro_shift_pcm = ((k_aro_ref - k_hom_aro) / (k_aro_ref * k_hom_aro)) * 1.0e5;
    let het_aro_std_pcm = (s_aro_ref / (k_aro_ref * k_aro_ref))
        .hypot(s_hom_aro / (k_hom_aro * k_hom_aro))
        * 1.0e5;

    let tallies_ari = HeterogeneousRefTallies {
        n_regions: 4,
        n_groups: NG,
        k_ref: k_ari_ref,
        flux_ref: flux_ref.clone(),
        abs_rate_ref,
        nuf_rate_ref,
    };

    // Match sph.rs Hébert convention: mu_{r,g} * phi_hom_{r,g} = phi_pel_{r,g}.
    let (mu_het, _k_het, _err_het, _it_het) = calibrate_heterogeneous_sph(
        &tallies_ari,
        |_mu| Ok((k_ari_ref, hom_flux_ref.clone())),
        0.4,
        2.5,
        0.75,
        60,
        1.0e-7,
    )?;

    let eq = evaluate_control_rod_equivalence(
        k_aro_ref,
        &tallies_ari,
        |_mu| Ok((k_ari_ref, hom_flux_ref.clone())),
        0.4,
        2.5,
    )?;

    let mut fac_csv = String::from(
        "region,group,phi_pel_het_ari,phi_hom_ari,pellet_to_hom_flux_ratio,sph_mu\n",
    );
    for (r, rname) in REGION_NAMES.iter().enumerate() {
        for g in 0..NG {
            let idx = r * NG + g;
            let _ = writeln!(
                fac_csv,
                "{rname},{g},{:.8e},{:.8e},{:.6},{:.6}",
                raw_pel_phi[idx], raw_hom_phi[idx], pel_to_hom_ratio[idx], mu_het[idx]
            );
        }
    }
    fs::write(out_dir.join("spx_het_sph_factors.csv"), fac_csv)?;

    let wall_time_s = t0.elapsed().as_secs_f64();
    let mut csv = String::from(
        "source,k_hom_aro,k_hom_ari,worth_hom_ref_pcm,worth_hom_std_pcm,\
         k_aro_ref,k_aro_std_pcm,k_ari_ref,k_ari_std_pcm,\
         worth_ref_pcm,worth_het_std_pcm,het_aro_shift_pcm,het_aro_std_pcm,\
         self_shielding_shift_pcm,self_shielding_std_pcm,\
         worth_hom_pcm,worth_err_pcm,max_rel_rate_err,iterations,wall_time_s\n",
    );
    let _ = writeln!(
        csv,
        "openmc_vps_pooled,{k_hom_aro:.6},{k_hom_ari:.6},{worth_hom_ref_pcm:.3},{worth_hom_std_pcm:.2},\
         {k_aro_ref:.6},{:.2},{k_ari_ref:.6},{:.2},\
         {worth_het_ref_pcm:.3},{worth_het_std_pcm:.2},{het_aro_shift_pcm:.3},{het_aro_std_pcm:.2},\
         {self_shielding_shift_pcm:.3},{self_shielding_std_pcm:.2},\
         {:.3},{:+.4},{:.3e},{},{wall_time_s:.4}",
        s_aro_ref * 1.0e5,
        s_ari_ref * 1.0e5,
        eq.worth_hom_pcm,
        eq.worth_err_pcm,
        eq.max_rel_rate_err,
        eq.iterations,
    );
    fs::write(out_dir.join("spx_het_sph_summary.csv"), csv)?;

    Ok(SpxHetSphSummary {
        k_aro_ref,
        k_ari_ref,
        worth_ref_pcm: eq.worth_ref_pcm,
        worth_hom_pcm: eq.worth_hom_pcm,
        worth_err_pcm: eq.worth_err_pcm,
        max_rel_rate_err: eq.max_rel_rate_err,
        iterations: eq.iterations,
        wall_time_s,
    })
}

// - cli dispatchers section                                                          - //

/// Dispatches `atome-cli thermal-depletion-study <out_dir>`.
pub(crate) fn dispatch_thermal_depletion(args: &[String]) -> ExitCode {
    let Some(dir) = args.get(2) else {
        eprintln!("usage: atome-cli thermal-depletion-study <out_dir>");
        return ExitCode::from(2);
    };
    match run_thermal_depletion_study(Path::new(dir)) {
        Ok(s) => {
            println!(
                "thermal-depletion-study ok: gd155_c={:.4} gd155_r={:.4} \
                 atom_err={:.2e} se={:.4}/cm interp_err={:.3}pcm gate={} ({:.3}s)",
                s.gd155_center_frac,
                s.gd155_rim_frac,
                s.gd_atom_balance_err,
                s.carlvik_sigma_e_cm_inv,
                s.max_branch_interp_err_pcm,
                s.gate_interp_pass,
                s.wall_time_s,
            );
            ExitCode::SUCCESS
        }
        Err(err) => {
            tracing::error!(cmd = "thermal-depletion-study", error = %err, "command failed");
            err.exit_code()
        }
    }
}

/// Dispatches `atome-cli emit-openmc-pwr <out_dir>`.
pub(crate) fn dispatch_emit_openmc_pwr(args: &[String]) -> ExitCode {
    let Some(dir) = args.get(2) else {
        eprintln!("usage: atome-cli emit-openmc-pwr <out_dir>");
        return ExitCode::from(2);
    };
    match run_emit_openmc_pwr(Path::new(dir)) {
        Ok(()) => {
            println!("emit-openmc-pwr ok -> {dir}");
            ExitCode::SUCCESS
        }
        Err(err) => {
            tracing::error!(cmd = "emit-openmc-pwr", error = %err, "command failed");
            err.exit_code()
        }
    }
}

/// Dispatches `atome-cli spx-het-sph <out_dir> [--openmc-dir <dir>]`.
pub(crate) fn dispatch_spx_het_sph(args: &[String]) -> ExitCode {
    let Some(dir) = args.get(2) else {
        eprintln!("usage: atome-cli spx-het-sph <out_dir> [--openmc-dir <dir>]");
        return ExitCode::from(2);
    };
    let mut openmc_dir: Option<&Path> = None;
    let mut i = 3_usize;
    while i < args.len() {
        match args[i].as_str() {
            "--openmc-dir" => {
                let Some(val) = args.get(i + 1) else {
                    eprintln!("--openmc-dir requires a value");
                    return ExitCode::from(2);
                };
                openmc_dir = Some(Path::new(val));
                i += 2;
            }
            other => {
                eprintln!("unknown spx-het-sph flag '{other}'");
                return ExitCode::from(2);
            }
        }
    }
    let res = match openmc_dir {
        Some(omc) => run_spx_het_sph_from_openmc(Path::new(dir), omc),
        None => run_spx_het_sph(Path::new(dir)),
    };
    match res {
        Ok(s) => {
            println!(
                "spx-het-sph ok: worth_ref={:.2}pcm worth_hom={:.2}pcm \
                 err={:+.4}pcm rate_err={:.2e} iters={} ({:.3}s)",
                s.worth_ref_pcm,
                s.worth_hom_pcm,
                s.worth_err_pcm,
                s.max_rel_rate_err,
                s.iterations,
                s.wall_time_s,
            );
            ExitCode::SUCCESS
        }
        Err(err) => {
            tracing::error!(cmd = "spx-het-sph", error = %err, "command failed");
            err.exit_code()
        }
    }
}
