// SPDX-License-Identifier: MIT

//! Rotating Kerr black hole study runner consuming `atome-astro`.
#![forbid(unsafe_code)]
#![allow(
    clippy::print_stdout,
    reason = "CLI model binary reports Bardeen shadow and parity summary"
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

fn write_shadow_csv(path: &Path, mass: f64) -> StudyResult<()> {
    let mut csv = String::from(
        "spin,r_plus_m,r_isco_m,alpha_left_m,alpha_right_m,shadow_width_m,\
         centroid_shift_m,max_abs_h,max_abs_dly\n",
    );
    for spin in [0.0_f64, 0.6, 0.998] {
        let r = kerr_bh_model::evaluate_bardeen_shadow(mass, spin)?;
        let width = r.alpha_right_m - r.alpha_left_m;
        let shift = f64::midpoint(r.alpha_left_m, r.alpha_right_m);
        let _ = writeln!(
            csv,
            "{:.3},{:.5},{:.5},{:.4},{:.4},{:.4},{:+.4},{:.3e},{:.3e}",
            r.spin,
            r.r_plus_m,
            r.r_isco_m,
            r.alpha_left_m,
            r.alpha_right_m,
            width,
            shift,
            r.max_abs_h,
            r.max_abs_dly
        );
    }
    fs::write(path, csv)
        .map_err(|e| StudyError::io(format!("write '{}'", path.display()), e))
}

fn write_oracle_csvs(out_dir: &Path) -> StudyResult<()> {
    fs::create_dir_all(out_dir)
        .map_err(|e| StudyError::io(format!("mkdir '{}'", out_dir.display()), e))?;
    let rep = atome_astro::oracles::black_hole::run_black_hole_oracles(48)
        .map_err(|e| StudyError::Runtime(format!("black-hole oracles: {e}")))?;
    let mut b_csv = String::from(
        "spin,n_angles,max_rel_err,rms_rel_err,alpha_left_m,alpha_right_m,passed\n",
    );
    for s in &rep.bardeen {
        let _ = writeln!(
            b_csv,
            "{:.3},{},{:.6e},{:.6e},{:.6},{:.6},{}",
            s.spin,
            s.n_angles,
            s.max_rel_err,
            s.rms_rel_err,
            s.alpha_left_m,
            s.alpha_right_m,
            s.passed
        );
    }
    fs::write(out_dir.join("oracle_bardeen_shadow.csv"), b_csv)
        .map_err(|e| StudyError::io("write oracle_bardeen_shadow.csv", e))?;

    let mut e_csv = String::from(
        "freq_ghz,flux,m_lin,v_circ,d_ring_m,ring_width_m,width_to_diameter,\
         beta2_re,beta2_im,beta2_mag,beta2_arg_rad,max_phys_violation\n",
    );
    for f in &rep.eht_gold.freqs {
        let wd = if f.ring_diameter_m > 0.0 {
            f.ring_width_m / f.ring_diameter_m
        } else {
            0.0
        };
        let _ = writeln!(
            e_csv,
            "{:.0},{:.6e},{:.6},{:.6},{:.4},{:.4},{:.4},{:.6},{:.6},{:.6},\
             {:.6},{:.3e}",
            f.freq_ghz,
            f.total_flux,
            f.m_lin,
            f.v_circ,
            f.ring_diameter_m,
            f.ring_width_m,
            wd,
            f.beta2.0,
            f.beta2.1,
            f.beta2.0.hypot(f.beta2.1),
            f.beta2.1.atan2(f.beta2.0),
            f.max_phys_violation
        );
    }
    fs::write(out_dir.join("oracle_eht_gold.csv"), e_csv)
        .map_err(|e| StudyError::io("write oracle_eht_gold.csv", e))?;
    Ok(())
}

fn print_help() {
    println!(
        "Usage: kerr-bh-model [--emit-shadow-csv <file> | --emit-oracles <dir>] \
         [--log-level <lvl>] [--log-format text|json] [--quiet|-q] [--log-no-time]"
    );
}

fn run(args: &[String]) -> StudyResult<()> {
    enum Mode<'a> {
        Verify,
        ShadowCsv(&'a str),
        Oracles(&'a str),
    }

    let mode = match args {
        [] => Mode::Verify,
        [flag, out] if flag == "--emit-shadow-csv" => Mode::ShadowCsv(out),
        [flag, out_dir] if flag == "--emit-oracles" => Mode::Oracles(out_dir),
        [flag] if flag == "--emit-shadow-csv" || flag == "--emit-oracles" => {
            return Err(StudyError::Usage(format!("{flag} requires a path value")));
        }
        [flag, ..] => {
            return Err(StudyError::Usage(format!("unknown argument '{flag}'")));
        }
    };

    let cfg_path = kerr_bh_model::default_config_path();
    let cfg = kerr_bh_model::load_config(&cfg_path)?;
    match mode {
        Mode::ShadowCsv(out) => {
            write_shadow_csv(Path::new(out), cfg.mass)?;
            println!("Wrote Bardeen shadow sweep to {out}");
        }
        Mode::Oracles(out_dir) => {
            write_oracle_csvs(Path::new(out_dir))?;
            println!("Wrote Kerr Bardeen & EHT Gold oracle CSVs to {out_dir}");
        }
        Mode::Verify => {
            let s = kerr_bh_model::run_kerr_verification(&cfg)?;
            println!(
                "Verified {} (a*={:.3} r_+={:.4}M r_isco={:.4}M \
                 shadow=[{:.3}, {:+.3}]M max_ulp={} red_bits=0x{:016x} sha256={})",
                s.study_id,
                s.shadow.spin,
                s.shadow.r_plus_m,
                s.shadow.r_isco_m,
                s.shadow.alpha_left_m,
                s.shadow.alpha_right_m,
                s.max_ulp_diff,
                s.red_bits,
                s.ppm_sha256
            );
        }
    }
    Ok(())
}

fn main() -> ExitCode {
    let raw_args: Vec<String> = env::args().skip(1).collect();
    let (log_cfg, args) = match parse_global_log_args(&raw_args) {
        Ok(parsed) => parsed,
        Err(err) => return finish_study_result("kerr-bh-model", Err(err)),
    };
    init_logging(&log_cfg);
    if args.iter().any(|a| a == "-h" || a == "--help") {
        print_help();
        return ExitCode::SUCCESS;
    }
    finish_study_result("kerr-bh-model", run(&args))
}
