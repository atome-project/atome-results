// SPDX-License-Identifier: MIT

//! Core, nodal, subchannel, pin-cutout, and coupled CPU benchmark drivers.

// - modules section                                                                  - //

pub(crate) mod atg_bench;
pub(crate) mod c5g7;
pub(crate) mod cpu_drivers;
pub(crate) mod nem_cmfd;
pub(crate) mod pin_cutout;
pub(crate) mod pin_cutout_uq;
pub(crate) mod scorecard;
pub(crate) mod spx_core;
pub(crate) mod subchannel_th;

pub use c5g7::{C5g7BenchOpts, C5g7BenchSummary, run_c5g7_bench};
pub use nem_cmfd::{NemCmfdSummary, run_nem_cmfd_bench};
pub use pin_cutout::{
    CutoutClusterSel, CutoutClusterSummary, PinCutoutOpts, PinCutoutSummary,
    run_pin_cutout_bench,
};
pub use scorecard::{run_oecd_sfr_bench, run_phenix_crw_bench, run_spx_scorecard};
pub use spx_core::{SpxBenchOpts, run_spx_bench};
pub use subchannel_th::{SubchannelBenchSummary, run_subchannel_bench};
