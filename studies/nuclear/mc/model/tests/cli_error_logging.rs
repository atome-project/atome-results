// SPDX-License-Identifier: MIT

//! Integration tests verifying `mc-model` CLI exit codes, `stdout`/`stderr`
//! routing, and structured logging flags.
#![forbid(unsafe_code)]

use std::process::Command;

// - tests section                                                                    - //

#[test]
fn help_prints_to_stdout_and_exits_zero() -> Result<(), Box<dyn std::error::Error>> {
    let out = Command::new(env!("CARGO_BIN_EXE_mc-model"))
        .arg("--help")
        .output()?;
    assert_eq!(out.status.code(), Some(0));
    let stdout = String::from_utf8_lossy(&out.stdout);
    assert!(stdout.contains("Usage: mc-model"), "stdout was: {stdout}");
    assert!(
        out.stderr.is_empty(),
        "expected clean stderr, got: {}",
        String::from_utf8_lossy(&out.stderr)
    );
    Ok(())
}

#[test]
fn unknown_flag_exits_two_on_stderr() -> Result<(), Box<dyn std::error::Error>> {
    let out = Command::new(env!("CARGO_BIN_EXE_mc-model"))
        .arg("--bogus")
        .output()?;
    assert_eq!(out.status.code(), Some(2));
    assert!(out.stdout.is_empty(), "expected clean stdout");
    let stderr = String::from_utf8_lossy(&out.stderr);
    assert!(stderr.contains("--bogus"), "stderr was: {stderr}");
    Ok(())
}

#[test]
fn json_logging_flags_preserve_clean_stdout_and_exit_two()
-> Result<(), Box<dyn std::error::Error>> {
    let out = Command::new(env!("CARGO_BIN_EXE_mc-model"))
        .args(["--log-format", "json", "--log-level", "debug", "--bogus"])
        .output()?;
    assert_eq!(out.status.code(), Some(2));
    assert!(out.stdout.is_empty(), "expected clean stdout");
    let stderr = String::from_utf8_lossy(&out.stderr);
    assert!(stderr.contains("--bogus"), "stderr was: {stderr}");
    assert!(!stderr.contains("panicked"), "unexpected panic: {stderr}");
    Ok(())
}
