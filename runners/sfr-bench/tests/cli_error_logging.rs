// SPDX-License-Identifier: MIT

//! CLI error-handling, exit-code, and structured `stderr` logging integration tests
//! for `atome-sfr-bench`.
#![allow(
    clippy::unwrap_used,
    reason = "integration tests fail fast on unexpected test harness errors"
)]

use std::process::Command;

// - functions section                                                                - //

fn bin() -> Command {
    Command::new(env!("CARGO_BIN_EXE_atome-sfr-bench"))
}

// - tests section                                                                    - //

#[test]
fn help_prints_usage_to_stdout_and_exits_zero() {
    let out = bin().arg("--help").output().unwrap();
    assert_eq!(out.status.code(), Some(0));
    let stdout = String::from_utf8_lossy(&out.stdout);
    let stderr = String::from_utf8_lossy(&out.stderr);
    assert!(stdout.contains("usage: atome-sfr-bench"), "stdout={stdout}");
    assert!(stderr.is_empty(), "stderr={stderr}");
}

#[test]
fn unknown_command_exits_two_on_stderr() {
    let out = bin().arg("definitely-not-a-command").output().unwrap();
    assert_eq!(out.status.code(), Some(2));
    let stdout = String::from_utf8_lossy(&out.stdout);
    let stderr = String::from_utf8_lossy(&out.stderr);
    assert!(stdout.is_empty(), "stdout={stdout}");
    assert!(stderr.contains("unknown command"), "stderr={stderr}");
}

#[test]
fn bad_log_level_exits_two_on_stderr() {
    let out = bin()
        .args(["--log-level", "loud", "verify-contracts"])
        .output()
        .unwrap();
    assert_eq!(out.status.code(), Some(2));
    let stdout = String::from_utf8_lossy(&out.stdout);
    let stderr = String::from_utf8_lossy(&out.stderr);
    assert!(stdout.is_empty(), "stdout={stdout}");
    assert!(stderr.contains("invalid --log-level"), "stderr={stderr}");
}

#[test]
fn missing_bundle_emits_json_error_on_stderr_and_exits_one() {
    let out = bin()
        .args([
            "--log-format",
            "json",
            "--log-level",
            "debug",
            "inspect-bundle",
            "/nonexistent/atome_missing_bundle_dir",
        ])
        .output()
        .unwrap();
    assert_eq!(out.status.code(), Some(1));
    let stdout = String::from_utf8_lossy(&out.stdout);
    let stderr = String::from_utf8_lossy(&out.stderr);
    assert!(stdout.is_empty(), "stdout={stdout}");
    let lines: Vec<&str> = stderr.lines().filter(|l| !l.trim().is_empty()).collect();
    assert!(!lines.is_empty(), "expected JSON log line on stderr");
    for line in lines {
        let parsed: serde_json::Value = serde_json::from_str(line).unwrap();
        assert!(parsed.is_object(), "line={line}");
    }
}

#[test]
fn quiet_flag_suppresses_info_and_keeps_error_exit_one() {
    let out = bin()
        .args([
            "--quiet",
            "--log-format",
            "json",
            "inspect-bundle",
            "/nonexistent/atome_missing_bundle_dir",
        ])
        .output()
        .unwrap();
    assert_eq!(out.status.code(), Some(1));
    let stderr = String::from_utf8_lossy(&out.stderr);
    assert!(stderr.contains("ERROR") || stderr.contains("\"level\":\"ERROR\""));
    assert!(!stderr.contains("\"level\":\"INFO\""));
    assert!(!stderr.contains("\"level\":\"DEBUG\""));
}
