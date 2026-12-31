// SPDX-License-Identifier: MIT

//! Contract and bundle verification CLI commands.

// - modules section                                                                  - //

pub(crate) mod contracts;

pub use contracts::{ContractsSummary, run_verify_contracts};
