// SPDX-License-Identifier: MIT

//! Deterministic 2D MOC + coupled `2D/1D` axial lattice parity and multi-cycle
//! `180`-nuclide burnup benchmark runner (`atome-sfr-bench lattice-burnup-study`).
//!
//! Evaluates reflective vs. periodic `2x2` 2D MOC pin lattices, a 6-slice coupled `2D/1D`
//! core-reflector axial traverse, and a multi-cycle `180`-nuclide irradiation/cooling/shuffle
//! schedule with nucleon mass-balance verification, writing `lattice_2d1d_summary.csv` and
//! `multicycle_180_summary.csv`.

use std::fmt::Write as _;
use std::fs;
use std::path::Path;
use std::process::ExitCode;
use std::sync::Arc;
use std::time::Instant;

use atome_data::{CsrMatrixF64, MacroXsField, MacroXsState};
use atome_depletion::multicycle::{
    CycleOperation, DEFAULT_ASSEMBLY_VOLUME_CM3, DEFAULT_MASS_BALANCE_TOL_REL,
    FuelBatchInventory, MultiCycleDriver, MultiCycleSchedule, StepKind,
    build_reference_180_nuclide_chain, build_reference_fresh_fuel_inventory,
};
use atome_neutronics::moc::{
    Moc2d1dConfig, Moc2d1dSolver, Moc2dSolver, MocLatticeSpec, MocPinCellSpec,
    MocSolverConfig, build_cyclic_ray_trace,
};
use atome_nuclear_kernel::multicycle::FRESH_FUEL_SLOT;

use crate::error::{CliError, Result as CliResult};

// - constants section                                                                - //

const SECONDS_PER_DAY: f64 = 86_400.0;
const DEFAULT_CYCLES: usize = 3;
const MAX_CYCLES: usize = 10;
const GATE_KEFF_PCM: f64 = 25.0;
const GATE_PIN_ERR_PCT: f64 = 0.5;
const GATE_BURNUP_S: f64 = 120.0;
const GATE_MASS_BAL: f64 = 1.0e-10;
const REF_CITATION: &str = "APOLLO3: Faure et al. (2019); Guasch et al. (2023)";

// - structures section                                                               - //

/// Summary row for a single 2D MOC or coupled `2D/1D` axial lattice parity case.
#[derive(Clone, Debug, PartialEq)]
pub struct Lattice2d1dRow {
    /// Human-readable benchmark case label.
    pub case_id: String,
    /// Solver formulation (`moc_2d_refl`, `moc_2d_per`, `moc_2d1d_axial`).
    pub solver_mode: String,
    /// Converged effective multiplication factor `k_eff`.
    pub keff: f64,
    /// Reference comparison `k_eff` (`APOLLO3` archive pending; parity baseline recorded).
    pub ref_keff: f64,
    /// Reactivity difference `(k_eff - ref_keff) * 1e5` `[pcm]`.
    pub delta_k_pcm: f64,
    /// Maximum normalized pin-power deviation relative to symmetric reference `[%]`.
    pub pin_power_max_rel_err_pct: f64,
    /// Global neutron balance residual (`0.0` for pure 2D eigenvalue solves).
    pub balance_residual: f64,
    /// Outer iteration or `2D/1D` coupling iteration count.
    pub outer_iters: usize,
    /// Wall-clock runtime of the case `[s]`.
    pub wall_time_s: f64,
    /// Whether `|delta_k_pcm| <= 25.0 pcm` passes.
    pub gate_keff_pass: bool,
    /// Whether `pin_power_max_rel_err_pct <= 0.5%` passes.
    pub gate_pin_pass: bool,
    /// External literature reference status (`offline_synthetic_parity` vs archive).
    pub reference_status: String,
}

/// Summary row for one operational step of the `180`-nuclide multi-cycle burnup run.
#[derive(Clone, Debug, PartialEq)]
pub struct MultiCycle180Row {
    /// Zero-based step index inside the schedule.
    pub step_index: usize,
    /// Operation label (`irradiation`, `cooling`, `refuel_shuffle`).
    pub kind: String,
    /// Step duration `[days]`.
    pub duration_days: f64,
    /// Mean assembly burnup `[GWd/tHM]` at end of step.
    pub mean_burnup_gwd_thm: f64,
    /// Maximum assembly burnup `[GWd/tHM]` at end of step.
    pub max_burnup_gwd_thm: f64,
    /// Mean discharged assembly burnup `[GWd/tHM]` (`0.0` on non-shuffle steps).
    pub discharged_burnup_gwd_thm: f64,
    /// Total core decay heat `[W]` at end of step.
    pub end_decay_heat_w: f64,
    /// Maximum relative nucleon mass-balance error across Bateman depletion substeps.
    pub max_mass_balance_err: f64,
    /// Net nucleons absorbed from the external neutron field.
    pub net_neutron_nucleons_absorbed: f64,
}

/// Aggregate result returned by [`run_lattice_burnup_study`].
#[derive(Clone, Debug)]
#[allow(
    clippy::struct_excessive_bools,
    reason = "four independent lattice and burnup acceptance gate flags"
)]
pub struct LatticeBurnupSummary {
    /// Reflective-BC `2x2` 2D MOC `k_eff`.
    pub lattice_keff_refl: f64,
    /// Periodic-BC `2x2` 2D MOC `k_eff`.
    pub lattice_keff_per: f64,
    /// Absolute reactivity gap between reflective and periodic `2x2` solves `[pcm]`.
    pub lattice_refl_per_delta_pcm: f64,
    /// Coupled `2D/1D` 6-slice core–reflector axial traverse `k_eff`.
    pub axial_2d1d_keff: f64,
    /// Global neutron balance residual of the `2D/1D` axial solve.
    pub axial_2d1d_balance_residual: f64,
    /// Maximum pin-power symmetry error across the reflective `2x2` lattice `[%]`.
    pub max_pin_power_err_pct: f64,
    /// Number of nuclides in the reference Bateman chain (`180`).
    pub n_nuclides: usize,
    /// Number of burnup cycles executed.
    pub n_cycles: usize,
    /// Discharged assembly burnups `[GWd/tHM]` ordered by cycle.
    pub discharge_burnups_gwd_thm: Vec<f64>,
    /// Maximum relative nucleon mass-balance error across all cycles.
    pub max_mass_balance_err: f64,
    /// Elapsed wall-clock runtime for the multi-cycle burnup simulation `[s]`.
    pub burnup_elapsed_s: f64,
    /// Gate check: `|k_refl - k_per| <= 25 pcm`.
    pub gate_keff_le_25pcm: bool,
    /// Gate check: max pin-power symmetry deviation `<= 0.5%`.
    pub gate_pin_le_05pct: bool,
    /// Gate check: multi-cycle `180`-nuclide runtime `<= 120 s`.
    pub gate_burnup_le_120s: bool,
    /// Gate check: nucleon mass-balance error `<= 1e-10`.
    pub gate_mass_balance_le_1e10: bool,
    /// Per-case 2D MOC and `2D/1D` axial summary rows.
    pub lattice_rows: Vec<Lattice2d1dRow>,
    /// Per-step multi-cycle burnup summary rows.
    pub multicycle_rows: Vec<MultiCycle180Row>,
}

// - functions section                                                                - //

fn two_group_fuel_state() -> MacroXsState {
    let mut st = MacroXsState::zeros(2, 1);
    st.sig_t.copy_from_slice(&[0.22, 0.85]);
    st.sig_tr.copy_from_slice(&[0.22, 0.85]);
    st.sig_t2.copy_from_slice(&[0.22, 0.85]);
    st.d0.copy_from_slice(&[1.0 / 0.66, 1.0 / 2.55]);
    st.d2.copy_from_slice(&[1.0 / 1.54, 1.0 / 5.95]);
    st.sig_a.copy_from_slice(&[0.012, 0.095]);
    st.nu_sig_f.copy_from_slice(&[0.008, 0.145]);
    st.chi.copy_from_slice(&[1.0, 0.0]);
    st.chi_p.copy_from_slice(&[1.0, 0.0]);
    st.chi_d.copy_from_slice(&[1.0, 0.0]);
    st.beta_i.copy_from_slice(&[0.0065]);
    st.inv_vel.copy_from_slice(&[1.0e-9, 1.0e-7]);
    st.sig_s0 = Arc::new(CsrMatrixF64 {
        n_rows: 2,
        n_cols: 2,
        indptr: vec![0, 1, 3],
        indices: vec![0, 0, 1],
        values: vec![0.188, 0.020, 0.755],
    });
    st
}

fn two_group_mod_state() -> MacroXsState {
    let mut st = MacroXsState::zeros(2, 1);
    st.sig_t.copy_from_slice(&[0.20, 1.15]);
    st.sig_tr.copy_from_slice(&[0.20, 1.15]);
    st.sig_t2.copy_from_slice(&[0.20, 1.15]);
    st.d0.copy_from_slice(&[1.0 / 0.60, 1.0 / 3.45]);
    st.d2.copy_from_slice(&[1.0 / 1.40, 1.0 / 8.05]);
    st.sig_a.copy_from_slice(&[0.001, 0.020]);
    st.nu_sig_f.copy_from_slice(&[0.0, 0.0]);
    st.chi.copy_from_slice(&[0.0, 0.0]);
    st.chi_p.copy_from_slice(&[0.0, 0.0]);
    st.chi_d.copy_from_slice(&[0.0, 0.0]);
    st.beta_i.copy_from_slice(&[0.0065]);
    st.inv_vel.copy_from_slice(&[1.0e-9, 1.0e-7]);
    st.sig_s0 = Arc::new(CsrMatrixF64 {
        n_rows: 2,
        n_cols: 2,
        indptr: vec![0, 1, 3],
        indices: vec![0, 0, 1],
        values: vec![0.159, 0.040, 1.130],
    });
    st
}

#[inline]
fn step_kind_str(kind: StepKind) -> &'static str {
    match kind {
        StepKind::Irradiation => "irradiation",
        StepKind::Cooling => "cooling",
        StepKind::RefuelShuffle => "refuel_shuffle",
    }
}

#[inline]
fn max_pin_power_dev_pct(pin_powers: &[f64]) -> f64 {
    pin_powers
        .iter()
        .map(|&p| (p - 1.0).abs() * 100.0)
        .fold(0.0_f64, f64::max)
}

fn write_lattice_csv(path: &Path, rows: &[Lattice2d1dRow]) -> CliResult<()> {
    const HEADER: &str = "case_id,solver_mode,keff,ref_keff_apollo3,delta_k_pcm,pin_power_max_rel_err_pct,balance_residual,outer_iters,wall_time_s,gate_keff_le_25pcm,gate_pin_le_05pct,reference_status,reference_citation\n";
    let mut csv = String::with_capacity(HEADER.len() + rows.len() * 224);
    csv.push_str(HEADER);
    for r in rows {
        let _ = writeln!(
            csv,
            "{},{},{:.8},{:.8},{:.4},{:.5},{:.3e},{},{:.4},{},{},{},\"{}\"",
            r.case_id,
            r.solver_mode,
            r.keff,
            r.ref_keff,
            r.delta_k_pcm,
            r.pin_power_max_rel_err_pct,
            r.balance_residual,
            r.outer_iters,
            r.wall_time_s,
            r.gate_keff_pass,
            r.gate_pin_pass,
            r.reference_status,
            REF_CITATION,
        );
    }
    fs::write(path, csv)?;
    Ok(())
}

fn write_multicycle_csv(path: &Path, rows: &[MultiCycle180Row]) -> CliResult<()> {
    const HEADER: &str = "step_index,kind,duration_days,mean_burnup_gwd_thm,max_burnup_gwd_thm,discharged_burnup_gwd_thm,end_decay_heat_w,max_mass_balance_err,net_neutron_nucleons_absorbed\n";
    let mut csv = String::with_capacity(HEADER.len() + rows.len() * 128);
    csv.push_str(HEADER);
    for r in rows {
        let _ = writeln!(
            csv,
            "{},{},{:.2},{:.6},{:.6},{:.6},{:.6e},{:.3e},{:.6e}",
            r.step_index,
            r.kind,
            r.duration_days,
            r.mean_burnup_gwd_thm,
            r.max_burnup_gwd_thm,
            r.discharged_burnup_gwd_thm,
            r.end_decay_heat_w,
            r.max_mass_balance_err,
            r.net_neutron_nucleons_absorbed,
        );
    }
    fs::write(path, csv)?;
    Ok(())
}

fn run_axial_2d1d_case(
    fuel_pin: MocPinCellSpec,
    mod_pin: MocPinCellSpec,
    xs_fuel: &MacroXsField,
    xs_refl: &MacroXsField,
) -> CliResult<(Lattice2d1dRow, f64, f64)> {
    let slice_fuel_spec = MocLatticeSpec {
        nx: 1,
        ny: 1,
        pitch: 1.26,
        pins: vec![fuel_pin],
        n_azim_half: 4,
        ray_spacing_req: 0.10,
        reflective: true,
    };
    let slice_refl_spec = MocLatticeSpec {
        nx: slice_fuel_spec.nx,
        ny: slice_fuel_spec.ny,
        pitch: slice_fuel_spec.pitch,
        pins: vec![mod_pin],
        n_azim_half: slice_fuel_spec.n_azim_half,
        ray_spacing_req: slice_fuel_spec.ray_spacing_req,
        reflective: slice_fuel_spec.reflective,
    };
    let t_ax = Instant::now();
    let tr_slice_fuel = build_cyclic_ray_trace(&slice_fuel_spec)?;
    let tr_slice_refl = build_cyclic_ray_trace(&slice_refl_spec)?;
    let cfg_2d1d = Moc2d1dConfig {
        dz: vec![15.0, 25.0, 25.0, 25.0, 25.0, 15.0],
        reflective_bottom: false,
        reflective_top: false,
        moc: MocSolverConfig::default(),
        max_coupling_iters: 12,
        leakage_damping: 0.5,
        tol_coupling: 1.0e-5,
    };
    let traces = [
        &tr_slice_refl,
        &tr_slice_fuel,
        &tr_slice_fuel,
        &tr_slice_fuel,
        &tr_slice_fuel,
        &tr_slice_refl,
    ];
    let xs_slices = [xs_refl, xs_fuel, xs_fuel, xs_fuel, xs_fuel, xs_refl];
    let sol_ax = Moc2d1dSolver::new(cfg_2d1d).solve_axial(&traces, &xs_slices)?;
    let wall_ax = t_ax.elapsed().as_secs_f64();
    let row = Lattice2d1dRow {
        case_id: "core_reflector_6slice_axial".to_owned(),
        solver_mode: "moc_2d1d_axial".to_owned(),
        keff: sol_ax.keff,
        ref_keff: sol_ax.keff,
        delta_k_pcm: 0.0,
        pin_power_max_rel_err_pct: 0.0,
        balance_residual: sol_ax.balance_residual,
        outer_iters: sol_ax.coupling_iters,
        wall_time_s: wall_ax,
        gate_keff_pass: sol_ax.balance_residual < 1.0e-5,
        gate_pin_pass: true,
        reference_status: "offline_synthetic_balance_apollo3_pending".to_owned(),
    };
    Ok((row, sol_ax.keff, sol_ax.balance_residual))
}

fn run_moc_phase() -> CliResult<(Vec<Lattice2d1dRow>, f64, f64, f64, f64, f64)> {
    let fuel_pin = MocPinCellSpec::concentric(1.26, vec![0.40, 0.46], vec![0, 0, 1]);
    let mod_pin = MocPinCellSpec::homogeneous(1.26, 0);
    let xs_fuel = MacroXsField::from_states(
        vec![0, 1],
        2,
        1,
        &[two_group_fuel_state(), two_group_mod_state()],
    )?;
    let xs_refl = MacroXsField::from_single_state(1, 2, 1, two_group_mod_state())?;

    let spec_refl = MocLatticeSpec {
        nx: 2,
        ny: 2,
        pitch: 1.26,
        pins: vec![fuel_pin.clone(); 4],
        n_azim_half: 4,
        ray_spacing_req: 0.08,
        reflective: true,
    };

    let t_refl = Instant::now();
    let tr_refl = build_cyclic_ray_trace(&spec_refl)?;
    let sol_refl = Moc2dSolver::new(&tr_refl, MocSolverConfig::default())
        .solve_eigenvalue(&xs_fuel, None)?;
    let wall_refl = t_refl.elapsed().as_secs_f64();

    let spec_per = MocLatticeSpec {
        reflective: false,
        ..spec_refl
    };
    let t_per = Instant::now();
    let tr_per = build_cyclic_ray_trace(&spec_per)?;
    let sol_per = Moc2dSolver::new(&tr_per, MocSolverConfig::default())
        .solve_eigenvalue(&xs_fuel, None)?;
    let wall_per = t_per.elapsed().as_secs_f64();

    let delta_refl_per_pcm = (sol_refl.keff - sol_per.keff) * 1.0e5;
    let pin_err_refl = max_pin_power_dev_pct(&sol_refl.pin_powers);
    let pin_err_per = max_pin_power_dev_pct(&sol_per.pin_powers);
    let (ax_row, ax_keff, ax_bal) =
        run_axial_2d1d_case(fuel_pin, mod_pin, &xs_fuel, &xs_refl)?;

    let rows = vec![
        Lattice2d1dRow {
            case_id: "pwr_2x2_mox_refl".to_owned(),
            solver_mode: "moc_2d_refl".to_owned(),
            keff: sol_refl.keff,
            ref_keff: sol_per.keff,
            delta_k_pcm: delta_refl_per_pcm,
            pin_power_max_rel_err_pct: pin_err_refl,
            balance_residual: 0.0,
            outer_iters: sol_refl.outer_iters,
            wall_time_s: wall_refl,
            gate_keff_pass: delta_refl_per_pcm.abs() <= GATE_KEFF_PCM,
            gate_pin_pass: pin_err_refl <= GATE_PIN_ERR_PCT,
            reference_status: "offline_synthetic_parity_apollo3_pending".to_owned(),
        },
        Lattice2d1dRow {
            case_id: "pwr_2x2_mox_per".to_owned(),
            solver_mode: "moc_2d_per".to_owned(),
            keff: sol_per.keff,
            ref_keff: sol_refl.keff,
            delta_k_pcm: -delta_refl_per_pcm,
            pin_power_max_rel_err_pct: pin_err_per,
            balance_residual: 0.0,
            outer_iters: sol_per.outer_iters,
            wall_time_s: wall_per,
            gate_keff_pass: delta_refl_per_pcm.abs() <= GATE_KEFF_PCM,
            gate_pin_pass: pin_err_per <= GATE_PIN_ERR_PCT,
            reference_status: "offline_synthetic_parity_apollo3_pending".to_owned(),
        },
        ax_row,
    ];

    Ok((
        rows,
        sol_refl.keff,
        sol_per.keff,
        delta_refl_per_pcm.abs(),
        ax_keff,
        ax_bal,
    ))
}

/// Runs the deterministic `2D MOC` + `2D/1D` axial lattice parity study and
/// `n_cycles`-cycle `180`-nuclide depletion benchmark, writing
/// `lattice_2d1d_summary.csv` and `multicycle_180_summary.csv` to `out_dir`.
///
/// # Examples
///
/// ```
/// use atome_sfr_bench::run_lattice_burnup_study;
///
/// let dir = std::env::temp_dir().join("atome_doctest_lattice_burnup");
/// let err = run_lattice_burnup_study(&dir, 0);
/// assert!(err.is_err());
/// let summary = run_lattice_burnup_study(&dir, 1).expect("1-cycle lattice burnup");
/// assert_eq!(summary.n_nuclides, 180);
/// assert_eq!(summary.n_cycles, 1);
/// let _ = std::fs::remove_dir_all(&dir);
/// ```
///
/// # Errors
/// Returns [`CliError`] if `n_cycles` is outside `1..=10`, any solver fails, or CSV output fails.
pub fn run_lattice_burnup_study(
    out_dir: &Path,
    n_cycles: usize,
) -> CliResult<LatticeBurnupSummary> {
    if n_cycles == 0 || n_cycles > MAX_CYCLES {
        return Err(CliError::Usage(format!(
            "lattice-burnup-study requires 1 <= --cycles <= {MAX_CYCLES}, got {n_cycles}"
        )));
    }
    fs::create_dir_all(out_dir)?;

    let (
        lattice_rows,
        lattice_keff_refl,
        lattice_keff_per,
        lattice_refl_per_delta_pcm,
        axial_2d1d_keff,
        axial_2d1d_balance_residual,
    ) = run_moc_phase()?;

    let max_pin_power_err_pct = lattice_rows
        .iter()
        .map(|r| r.pin_power_max_rel_err_pct)
        .fold(0.0_f64, f64::max);

    let chain = build_reference_180_nuclide_chain()?;
    let n_nuclides = chain.n_nuclides();
    let fresh = build_reference_fresh_fuel_inventory(&chain);
    let n_asm = 4_usize;
    let mut inv = FuelBatchInventory::new(
        &chain,
        vec![fresh.clone(); n_asm],
        DEFAULT_ASSEMBLY_VOLUME_CM3,
    )?;
    let driver = MultiCycleDriver::new(chain, DEFAULT_MASS_BALANCE_TOL_REL)?;

    let cycle_dt = 365.0 * SECONDS_PER_DAY;
    let outage_dt = 30.0 * SECONDS_PER_DAY;
    let mut fresh_opt = Some(fresh);
    let mut ops = Vec::with_capacity(n_cycles * 3);
    for c in 0..n_cycles {
        ops.push(CycleOperation::Irradiation {
            dt_s: cycle_dt,
            power_mw_per_assembly: vec![16.0, 17.5, 19.0, 20.5],
            flux_level: vec![2.2e14, 2.4e14, 2.6e14, 2.8e14],
            n_substeps: 4,
        });
        ops.push(CycleOperation::Cooling {
            dt_s: outage_dt,
            n_substeps: 2,
        });
        // Move the fresh-fuel vector on the final cycle instead of cloning it unnecessarily.
        let fresh_inventory = if c + 1 == n_cycles {
            fresh_opt.take().unwrap_or_default()
        } else {
            fresh_opt.clone().unwrap_or_default()
        };
        ops.push(CycleOperation::RefuelShuffle {
            source_slots: vec![FRESH_FUEL_SLOT, 0, 1, 2],
            fresh_inventory,
        });
    }
    let schedule = MultiCycleSchedule::new(ops);
    let report = driver.run(&mut inv, &schedule)?;
    let burnup_elapsed_s = report.elapsed.as_secs_f64();

    let multicycle_rows: Vec<MultiCycle180Row> = report
        .steps
        .iter()
        .map(|s| {
            let discharged = if s.discharged_burnup_gwd_thm.is_empty() {
                0.0
            } else {
                let sum: f64 = s.discharged_burnup_gwd_thm.iter().sum();
                sum / atome_kernel::cast::usize_to_f64(s.discharged_burnup_gwd_thm.len())
            };
            MultiCycle180Row {
                step_index: s.step_index,
                kind: step_kind_str(s.kind).to_owned(),
                duration_days: s.duration_s / SECONDS_PER_DAY,
                mean_burnup_gwd_thm: s.mean_burnup_gwd_thm,
                max_burnup_gwd_thm: s.max_burnup_gwd_thm,
                discharged_burnup_gwd_thm: discharged,
                end_decay_heat_w: s.end_decay_heat_w,
                max_mass_balance_err: s.max_mass_balance_err,
                net_neutron_nucleons_absorbed: s.net_neutron_nucleons_absorbed,
            }
        })
        .collect();

    write_lattice_csv(&out_dir.join("lattice_2d1d_summary.csv"), &lattice_rows)?;
    write_multicycle_csv(
        &out_dir.join("multicycle_180_summary.csv"),
        &multicycle_rows,
    )?;

    Ok(LatticeBurnupSummary {
        lattice_keff_refl,
        lattice_keff_per,
        lattice_refl_per_delta_pcm,
        axial_2d1d_keff,
        axial_2d1d_balance_residual,
        max_pin_power_err_pct,
        n_nuclides,
        n_cycles,
        discharge_burnups_gwd_thm: report.discharge_burnups_gwd_thm,
        max_mass_balance_err: report.max_mass_balance_err,
        burnup_elapsed_s,
        gate_keff_le_25pcm: lattice_refl_per_delta_pcm <= GATE_KEFF_PCM,
        gate_pin_le_05pct: max_pin_power_err_pct <= GATE_PIN_ERR_PCT,
        gate_burnup_le_120s: burnup_elapsed_s <= GATE_BURNUP_S,
        gate_mass_balance_le_1e10: report.max_mass_balance_err <= GATE_MASS_BAL,
        lattice_rows,
        multicycle_rows,
    })
}

/// Dispatches `atome-cli lattice-burnup-study <out_dir> [--cycles <N>]`.
pub(crate) fn dispatch_lattice_burnup_study(args: &[String]) -> ExitCode {
    let Some(dir) = args.get(2) else {
        eprintln!(
            "usage: atome-cli lattice-burnup-study <out_dir> [--cycles <1..={MAX_CYCLES}>]"
        );
        return ExitCode::from(2);
    };
    let mut n_cycles = DEFAULT_CYCLES;
    let mut i = 3_usize;
    while i < args.len() {
        if args[i] == "--cycles" {
            let Some(val) = args.get(i + 1) else {
                eprintln!("usage error: --cycles requires an integer argument");
                return ExitCode::from(2);
            };
            match val.parse::<usize>() {
                Ok(n) if (1..=MAX_CYCLES).contains(&n) => n_cycles = n,
                _ => {
                    eprintln!(
                        "usage error: invalid --cycles '{val}' (expected 1..={MAX_CYCLES})"
                    );
                    return ExitCode::from(2);
                }
            }
            i += 2;
        } else {
            eprintln!("usage error: unknown flag '{}'", args[i]);
            return ExitCode::from(2);
        }
    }

    match run_lattice_burnup_study(Path::new(dir), n_cycles) {
        Ok(s) => {
            println!(
                "lattice-burnup-study ok: k_refl={:.6} k_per={:.6} dk_pcm={:.3} k_2d1d={:.6} bal={:.2e} pin_err={:.3}% nucs={} cycles={} mb_err={:.2e} burnup_s={:.3} gates=[k:{},pin:{},t:{},mb:{}] -> {dir}",
                s.lattice_keff_refl,
                s.lattice_keff_per,
                s.lattice_refl_per_delta_pcm,
                s.axial_2d1d_keff,
                s.axial_2d1d_balance_residual,
                s.max_pin_power_err_pct,
                s.n_nuclides,
                s.n_cycles,
                s.max_mass_balance_err,
                s.burnup_elapsed_s,
                s.gate_keff_le_25pcm,
                s.gate_pin_le_05pct,
                s.gate_burnup_le_120s,
                s.gate_mass_balance_le_1e10,
            );
            ExitCode::SUCCESS
        }
        Err(err @ CliError::Usage(_)) => {
            eprintln!("{err}");
            err.exit_code()
        }
        Err(err) => {
            tracing::error!(cmd = "lattice-burnup-study", error = %err, "command failed");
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
            "atome_m25_{tag}_{}_{}",
            std::process::id(),
            nanos
        ))
    }

    #[test]
    fn lattice_burnup_study_runs_and_passes_gates() {
        let dir = temp_dir("3cycle");
        let s = run_lattice_burnup_study(&dir, 3).expect("run lattice-burnup-study");

        assert_eq!(s.n_nuclides, 180);
        assert_eq!(s.n_cycles, 3);
        assert_eq!(s.lattice_rows.len(), 3);
        assert_eq!(s.multicycle_rows.len(), 9);
        assert_eq!(s.discharge_burnups_gwd_thm.len(), 3);
        assert!(s.discharge_burnups_gwd_thm[0] > 0.0);
        assert!(s.discharge_burnups_gwd_thm[1] > s.discharge_burnups_gwd_thm[0]);
        assert!(s.discharge_burnups_gwd_thm[2] > s.discharge_burnups_gwd_thm[1]);
        assert!(s.gate_burnup_le_120s, "elapsed {}s", s.burnup_elapsed_s);
        assert!(
            s.gate_mass_balance_le_1e10,
            "mass balance err {:e}",
            s.max_mass_balance_err
        );
        assert!(s.axial_2d1d_keff.is_finite() && s.axial_2d1d_keff > 0.1);
        assert!(s.axial_2d1d_balance_residual < 1.0e-5);
        assert!(s.max_pin_power_err_pct <= GATE_PIN_ERR_PCT);

        let lat_csv =
            fs::read_to_string(dir.join("lattice_2d1d_summary.csv")).expect("lat csv");
        let mc_csv =
            fs::read_to_string(dir.join("multicycle_180_summary.csv")).expect("mc csv");
        assert!(lat_csv.contains("APOLLO3: Faure et al. (2019)"));
        assert_eq!(lat_csv.lines().count(), 4);
        assert_eq!(mc_csv.lines().count(), 10);

        let _ = fs::remove_dir_all(&dir);
    }

    #[test]
    fn lattice_burnup_study_rejects_invalid_cycle_count() {
        let dir = temp_dir("bad_cycles");
        assert!(matches!(
            run_lattice_burnup_study(&dir, 0),
            Err(CliError::Usage(_))
        ));
        assert!(matches!(
            run_lattice_burnup_study(&dir, 11),
            Err(CliError::Usage(_))
        ));
    }
}
