// SPDX-License-Identifier: MIT

//! Multi-population N-body galaxy study runner consuming `atome-astro`.
#![forbid(unsafe_code)]
#![allow(
    clippy::print_stdout,
    reason = "CLI model binary reports conservation and rotation-curve summary"
)]

use std::env;
use std::fmt::Write as _;
use std::fs;
use std::path::Path;
use std::process::ExitCode;

use atome_study_cli::{
    StudyError, StudyResult, finish_study_result, init_logging, parse_global_log_args,
};

// - main section                                                                     - //

fn write_visual_csvs(
    out_dir: &Path,
    cfg: &galaxy_nbody_model::GalaxyStudyConfig,
) -> StudyResult<()> {
    let (parity, spiral, merger, curve) = galaxy_nbody_model::run_visual_summary(cfg)?;
    let mut cons = String::from(
        "scenario,solver,n_particles,steps,e0,ef,rel_energy_drift,virial_ratio,\
         momentum_drift,energy_bits,pos0_bits\n",
    );
    for (name, solver, m) in [
        ("parity_cluster", "direct", parity),
        ("isolated_spiral", "tree", spiral),
        ("major_merger", "tree", merger),
    ] {
        let _ = writeln!(
            cons,
            "{name},{solver},{},{},{:.9e},{:.9e},{:+.3e},{:.4},{:.3e},\
             0x{:016x},0x{:016x}",
            m.n_particles,
            m.steps,
            m.e0,
            m.ef,
            m.rel_energy_drift,
            m.virial_ratio,
            m.momentum_drift,
            m.energy_bits,
            m.pos0_bits
        );
    }
    let cons_path = out_dir.join("conservation_summary.csv");
    fs::write(&cons_path, cons)
        .map_err(|e| StudyError::io(format!("write '{}'", cons_path.display()), e))?;

    let mut rc = String::from("r_mid,v_circ_mean,particle_count\n");
    for bin in &curve {
        let _ = writeln!(rc, "{:.3},{:.5},{}", bin.r_mid, bin.v_circ_mean, bin.count);
    }
    let rc_path = out_dir.join("rotation_curve.csv");
    fs::write(&rc_path, rc)
        .map_err(|e| StudyError::io(format!("write '{}'", rc_path.display()), e))?;
    Ok(())
}

fn write_oracle_csvs(out_dir: &Path) -> StudyResult<()> {
    fs::create_dir_all(out_dir)
        .map_err(|e| StudyError::io(format!("mkdir '{}'", out_dir.display()), e))?;
    let rep = atome_astro::oracles::galaxy::run_galaxy_oracles()
        .map_err(|e| StudyError::Runtime(format!("galaxy oracles: {e}")))?;
    let mut sod_csv = String::from(
        "m_side,tiles_x_r,n_particles,steps,t_end,l1_rho,l2_rho,\
         l1_pressure,l2_pressure,l1_vel,passed\n",
    );
    for s in &rep.sod {
        let _ = writeln!(
            sod_csv,
            "{},{},{},{},{:.5},{:.6},{:.6},{:.6},{:.6},{:.6},{}",
            s.m_side,
            s.tiles_x_r,
            s.n_particles,
            s.steps,
            s.t_end,
            s.l1_rho,
            s.l2_rho,
            s.l1_pressure,
            s.l2_pressure,
            s.l1_vel,
            s.passed
        );
    }
    fs::write(out_dir.join("oracle_sod_convergence.csv"), sod_csv)
        .map_err(|e| StudyError::io("write oracle_sod_convergence.csv", e))?;

    let mut sed_csv = String::from(
        "n_side,n_particles,r1_meas,r1_exact,r2_meas,r2_exact,exponent,\
         rel_energy_err,l1_rho_profile,l2_rho_profile,l1_p_profile,passed\n",
    );
    for s in &rep.sedov {
        let _ = writeln!(
            sed_csv,
            "{},{},{:.6},{:.6},{:.6},{:.6},{:.6},{:.6e},{:.6},{:.6},{:.6},{}",
            s.n_side,
            s.n_particles,
            s.r1_meas,
            s.r1_exact,
            s.r2_meas,
            s.r2_exact,
            s.exponent,
            s.rel_energy_err,
            s.l1_rho_profile,
            s.l2_rho_profile,
            s.l1_p_profile,
            s.passed
        );
    }
    fs::write(out_dir.join("oracle_sedov_convergence.csv"), sed_csv)
        .map_err(|e| StudyError::io("write oracle_sedov_convergence.csv", e))?;

    let mut g_csv =
        String::from("solver,theta,n_particles,p50,p90,p95,p99,max_err,rms_err\n");
    for g in &rep.gravity_cdf {
        let _ = writeln!(
            g_csv,
            "{},{:.2},{},{:.6e},{:.6e},{:.6e},{:.6e},{:.6e},{:.6e}",
            g.solver,
            g.theta,
            g.n_particles,
            g.p50,
            g.p90,
            g.p95,
            g.p99,
            g.max_err,
            g.rms_err
        );
    }
    fs::write(out_dir.join("oracle_gravity_cdf.csv"), g_csv)
        .map_err(|e| StudyError::io("write oracle_gravity_cdf.csv", e))?;

    let mut d_csv = String::from(
        "tau_mid_v,inclination_deg,tau_analytic_v,tau_grid_v,\
         trans_analytic,trans_mc,rel_tau_err,abs_trans_err,hg_scat_flux\n",
    );
    for p in &rep.pascucci {
        let _ = writeln!(
            d_csv,
            "{:.2},{:.2},{:.6},{:.6},{:.6},{:.6},{:.6},{:.6},{:.6e}",
            p.tau_mid_v,
            p.inclination_deg,
            p.tau_analytic_v,
            p.tau_grid_v,
            p.trans_analytic,
            p.trans_mc,
            p.rel_tau_err,
            p.abs_trans_err,
            p.hg_scat_flux
        );
    }
    fs::write(out_dir.join("oracle_dust_pascucci.csv"), d_csv)
        .map_err(|e| StudyError::io("write oracle_dust_pascucci.csv", e))?;
    Ok(())
}

fn print_help() {
    println!(
        "Usage: galaxy-nbody-model [--emit-csvs <dir> | --emit-oracles <dir>] \
         [--log-level <lvl>] [--log-format text|json] [--quiet|-q] [--log-no-time]"
    );
}

fn run(args: &[String]) -> StudyResult<()> {
    enum Mode<'a> {
        Verify,
        Csvs(&'a str),
        Oracles(&'a str),
    }

    let mode = match args {
        [] => Mode::Verify,
        [flag, out_dir] if flag == "--emit-csvs" => Mode::Csvs(out_dir),
        [flag, out_dir] if flag == "--emit-oracles" => Mode::Oracles(out_dir),
        [flag] if flag == "--emit-csvs" || flag == "--emit-oracles" => {
            return Err(StudyError::Usage(format!("{flag} requires a directory")));
        }
        [flag, ..] => {
            return Err(StudyError::Usage(format!("unknown argument '{flag}'")));
        }
    };

    let cfg_path = galaxy_nbody_model::default_config_path();
    let cfg = galaxy_nbody_model::load_config(&cfg_path)?;
    match mode {
        Mode::Csvs(out_dir) => {
            write_visual_csvs(Path::new(out_dir), &cfg)?;
            println!("Wrote galaxy conservation and rotation-curve CSVs to {out_dir}");
        }
        Mode::Oracles(out_dir) => {
            write_oracle_csvs(Path::new(out_dir))?;
            println!("Wrote galaxy quantitative oracle CSVs to {out_dir}");
        }
        Mode::Verify => {
            let s = galaxy_nbody_model::run_galaxy_verification(&cfg)?;
            println!(
                "Verified {} (parity dE/E={:+.3e} energy_bits=0x{:016x} | \
                 spiral virial={:.3} v_peak={:.3} | merger virial={:.3} | preview={} px)",
                s.study_id,
                s.parity.rel_energy_drift,
                s.parity.energy_bits,
                s.spiral.virial_ratio,
                s.peak_v_circ,
                s.merger.virial_ratio,
                s.preview_pixels
            );
        }
    }
    Ok(())
}

fn main() -> ExitCode {
    let raw_args: Vec<String> = env::args().skip(1).collect();
    let (log_cfg, args) = match parse_global_log_args(&raw_args) {
        Ok(parsed) => parsed,
        Err(err) => return finish_study_result("galaxy-nbody-model", Err(err)),
    };
    init_logging(&log_cfg);
    if args.iter().any(|a| a == "-h" || a == "--help") {
        print_help();
        return ExitCode::SUCCESS;
    }
    finish_study_result("galaxy-nbody-model", run(&args))
}
