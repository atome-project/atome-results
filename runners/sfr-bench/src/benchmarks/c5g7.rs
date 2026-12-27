// SPDX-License-Identifier: MIT

//! Exact OECD/NEA C5G7 2D heterogeneous 7-group MOX benchmark runner
//! (`atome-sfr-bench c5g7-bench`) using [`Moc2dSolver`] with mixed reflective/vacuum
//! boundary conditions (`[Reflective, Vacuum, Vacuum, Reflective]`).
//!
//! Reference: OECD/NEA *Benchmark on Deterministic Transport Calculations Without Spatial
//! Homogenisation -- A 2-D/3-D MOX Fuel Assembly Benchmark* (NEA/NSC/DOC(2003)16):
//! MCNP reference `k_eff = 1.18655 +/- 0.00006`.

use std::fmt::Write as _;
use std::fs;
use std::path::Path;
use std::process::ExitCode;
use std::sync::Arc;
use std::time::Instant;

use atome_data::{CsrMatrixF64, MacroXsField, MacroXsState};
use atome_neutronics::moc::{
    Moc2dSolver, MocLatticeSpec, MocPinCellSpec, MocSideBc, MocSolverConfig,
    build_cyclic_ray_trace_with_options,
};

use crate::error::Result as CliResult;

// - constants section                                                                - //

/// Number of energy groups in the OECD/NEA C5G7 benchmark.
pub(crate) const C5G7_GROUPS: usize = 7;

/// Pin-cell pitch `[cm]`.
pub(crate) const C5G7_PITCH_CM: f64 = 1.26;

/// Homogenized fuel/tube outer radius `[cm]`.
pub(crate) const C5G7_PIN_RADIUS_CM: f64 = 0.54;

/// Published OECD/NEA MCNP 2D reference eigenvalue `k_eff`.
pub(crate) const C5G7_REF_KEFF: f64 = 1.186_55;

/// Published OECD/NEA MCNP 2D reference 1-sigma uncertainty.
pub(crate) const C5G7_REF_SIGMA: f64 = 0.000_06;

/// Material table `(sig_t, sig_a, nu_sig_f, chi, sig_s0[g_to][g_from])` extracted
/// verbatim from the official OECD/NEA C5G7 7-group benchmark (MIT `OpenMOC` archive).
#[allow(
    clippy::type_complexity,
    clippy::unreadable_literal,
    reason = "compact compile-time C5G7 material table copied verbatim from reference"
)]
const C5G7_MATERIALS: [([f64; 7], [f64; 7], [f64; 7], [f64; 7], [[f64; 7]; 7]); 7] = [
    // 0: UO2
    (
        [
            1.7794900e-01,
            3.2980500e-01,
            4.8038800e-01,
            5.5436700e-01,
            3.1180100e-01,
            3.9516800e-01,
            5.6440600e-01,
        ],
        [
            8.0245571e-03,
            3.7175969e-03,
            2.6768800e-02,
            9.6235600e-02,
            3.0019740e-02,
            1.1126020e-01,
            2.8278020e-01,
        ],
        [
            2.0059980e-02,
            2.0273030e-03,
            1.5705990e-02,
            4.5183010e-02,
            4.3342080e-02,
            2.0209010e-01,
            5.2571050e-01,
        ],
        [
            5.8791000e-01,
            4.1176000e-01,
            3.3906000e-04,
            1.1761000e-07,
            0.0000000e+00,
            0.0000000e+00,
            0.0000000e+00,
        ],
        [
            [
                1.2753700e-01,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
            ],
            [
                4.2378000e-02,
                3.2445600e-01,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
            ],
            [
                9.4374000e-06,
                1.6314000e-03,
                4.5094000e-01,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
            ],
            [
                5.5163000e-09,
                3.1427000e-09,
                2.6792000e-03,
                4.5256500e-01,
                1.2525000e-04,
                0.0000000e+00,
                0.0000000e+00,
            ],
            [
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                5.5664000e-03,
                2.7140100e-01,
                1.2968000e-03,
                0.0000000e+00,
            ],
            [
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                1.0255000e-02,
                2.6580200e-01,
                8.5458000e-03,
            ],
            [
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                1.0021000e-08,
                1.6809000e-02,
                2.7308000e-01,
            ],
        ],
    ),
    // 1: MOX-4.3%
    (
        [
            1.7873100e-01,
            3.3084900e-01,
            4.8377200e-01,
            5.6692200e-01,
            4.2622700e-01,
            6.7899700e-01,
            6.8285200e-01,
        ],
        [
            8.4337660e-03,
            3.7574984e-03,
            2.7969800e-02,
            1.0420960e-01,
            1.3993983e-01,
            4.0917990e-01,
            4.0935020e-01,
        ],
        [
            2.1753000e-02,
            2.5351030e-03,
            1.6267990e-02,
            6.5474100e-02,
            3.0724090e-02,
            6.6665100e-01,
            7.1399040e-01,
        ],
        [
            5.8791000e-01,
            4.1176000e-01,
            3.3906000e-04,
            1.1761000e-07,
            0.0000000e+00,
            0.0000000e+00,
            0.0000000e+00,
        ],
        [
            [
                1.2887600e-01,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
            ],
            [
                4.1413000e-02,
                3.2545200e-01,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
            ],
            [
                8.2290000e-06,
                1.6395000e-03,
                4.5318800e-01,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
            ],
            [
                5.0405000e-09,
                1.5982000e-09,
                2.6142000e-03,
                4.5717300e-01,
                1.6046000e-04,
                0.0000000e+00,
                0.0000000e+00,
            ],
            [
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                5.5394000e-03,
                2.7681400e-01,
                2.0051000e-03,
                0.0000000e+00,
            ],
            [
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                9.3127000e-03,
                2.5296200e-01,
                8.4948000e-03,
            ],
            [
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                9.1656000e-09,
                1.4850000e-02,
                2.6500700e-01,
            ],
        ],
    ),
    // 2: MOX-7%
    (
        [
            1.8132300e-01,
            3.3436800e-01,
            4.9378500e-01,
            5.9121600e-01,
            4.7419800e-01,
            8.3360100e-01,
            8.5360300e-01,
        ],
        [
            9.0654844e-03,
            4.2963978e-03,
            3.2880900e-02,
            1.2203040e-01,
            1.8297990e-01,
            5.6846000e-01,
            5.8520950e-01,
        ],
        [
            2.3813950e-02,
            3.8586890e-03,
            2.4134000e-02,
            9.4366220e-02,
            4.5769880e-02,
            9.2818140e-01,
            1.0432000e+00,
        ],
        [
            5.8791000e-01,
            4.1176000e-01,
            3.3906000e-04,
            1.1761000e-07,
            0.0000000e+00,
            0.0000000e+00,
            0.0000000e+00,
        ],
        [
            [
                1.3045700e-01,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
            ],
            [
                4.1792000e-02,
                3.2842800e-01,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
            ],
            [
                8.5105000e-06,
                1.6436000e-03,
                4.5837100e-01,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
            ],
            [
                5.1329000e-09,
                2.2017000e-09,
                2.5331000e-03,
                4.6370900e-01,
                1.7619000e-04,
                0.0000000e+00,
                0.0000000e+00,
            ],
            [
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                5.4766000e-03,
                2.8231300e-01,
                2.2760000e-03,
                0.0000000e+00,
            ],
            [
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                8.7289000e-03,
                2.4975100e-01,
                8.8645000e-03,
            ],
            [
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                9.0016000e-09,
                1.3114000e-02,
                2.5952900e-01,
            ],
        ],
    ),
    // 3: MOX-8.7%
    (
        [
            1.8304500e-01,
            3.3670500e-01,
            5.0050700e-01,
            6.0617400e-01,
            5.0275400e-01,
            9.2102800e-01,
            9.5523100e-01,
        ],
        [
            9.4862976e-03,
            4.6556974e-03,
            3.6240100e-02,
            1.3272000e-01,
            2.0839972e-01,
            6.5870040e-01,
            6.9016990e-01,
        ],
        [
            2.5186000e-02,
            4.7395090e-03,
            2.9478050e-02,
            1.1225000e-01,
            5.5303010e-02,
            1.0749990e+00,
            1.2392980e+00,
        ],
        [
            5.8791000e-01,
            4.1176000e-01,
            3.3906000e-04,
            1.1761000e-07,
            0.0000000e+00,
            0.0000000e+00,
            0.0000000e+00,
        ],
        [
            [
                1.3150400e-01,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
            ],
            [
                4.2046000e-02,
                3.3040300e-01,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
            ],
            [
                8.6972000e-06,
                1.6463000e-03,
                4.6179200e-01,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
            ],
            [
                5.1938000e-09,
                2.6006000e-09,
                2.4749000e-03,
                4.6802100e-01,
                1.8597000e-04,
                0.0000000e+00,
                0.0000000e+00,
            ],
            [
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                5.4330000e-03,
                2.8577100e-01,
                2.3916000e-03,
                0.0000000e+00,
            ],
            [
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                8.3973000e-03,
                2.4761400e-01,
                8.9681000e-03,
            ],
            [
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                8.9280000e-09,
                1.2322000e-02,
                2.5609300e-01,
            ],
        ],
    ),
    // 4: Guide Tube
    (
        [
            1.2603200e-01,
            2.9316000e-01,
            2.8424000e-01,
            2.8096000e-01,
            3.3444000e-01,
            5.6564000e-01,
            1.1721500e+00,
        ],
        [
            5.1127716e-04,
            7.5452100e-05,
            3.1543000e-04,
            1.1582000e-03,
            3.3974670e-03,
            9.1877400e-03,
            2.3238000e-02,
        ],
        [
            0.0000000e+00,
            0.0000000e+00,
            0.0000000e+00,
            0.0000000e+00,
            0.0000000e+00,
            0.0000000e+00,
            0.0000000e+00,
        ],
        [
            0.0000000e+00,
            0.0000000e+00,
            0.0000000e+00,
            0.0000000e+00,
            0.0000000e+00,
            0.0000000e+00,
            0.0000000e+00,
        ],
        [
            [
                6.6165900e-02,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
            ],
            [
                5.9070000e-02,
                2.4037700e-01,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
            ],
            [
                2.8334000e-04,
                5.2435000e-02,
                1.8329700e-01,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
            ],
            [
                1.4622000e-06,
                2.4990000e-04,
                9.2397000e-02,
                7.8851100e-02,
                3.7333000e-05,
                0.0000000e+00,
                0.0000000e+00,
            ],
            [
                2.0642000e-08,
                1.9239000e-05,
                6.9446000e-03,
                1.7014000e-01,
                9.9737200e-02,
                9.1726000e-04,
                0.0000000e+00,
            ],
            [
                0.0000000e+00,
                2.9875000e-06,
                1.0803000e-03,
                2.5881000e-02,
                2.0679000e-01,
                3.1676500e-01,
                4.9792000e-02,
            ],
            [
                0.0000000e+00,
                4.2140000e-07,
                2.0567000e-04,
                4.9297000e-03,
                2.4478000e-02,
                2.3877000e-01,
                1.0991200e+00,
            ],
        ],
    ),
    // 5: Fission Chamber
    (
        [
            1.2603200e-01,
            2.9316000e-01,
            2.8425000e-01,
            2.8102000e-01,
            3.3446000e-01,
            5.6564000e-01,
            1.1721400e+00,
        ],
        [
            5.1127716e-04,
            7.5452100e-05,
            3.1607000e-04,
            1.1675000e-03,
            3.3976600e-03,
            9.1885800e-03,
            2.3247000e-02,
        ],
        [
            1.3234010e-08,
            1.4345000e-08,
            1.1285990e-06,
            1.2762990e-05,
            3.5385020e-07,
            1.7400990e-06,
            5.0633020e-06,
        ],
        [
            5.8791000e-01,
            4.1176000e-01,
            3.3906000e-04,
            1.1761000e-07,
            0.0000000e+00,
            0.0000000e+00,
            0.0000000e+00,
        ],
        [
            [
                6.6165900e-02,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
            ],
            [
                5.9070000e-02,
                2.4037700e-01,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
            ],
            [
                2.8334000e-04,
                5.2435000e-02,
                1.8342500e-01,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
            ],
            [
                1.4622000e-06,
                2.4990000e-04,
                9.2288000e-02,
                7.9076900e-02,
                3.7340000e-05,
                0.0000000e+00,
                0.0000000e+00,
            ],
            [
                2.0642000e-08,
                1.9239000e-05,
                6.9365000e-03,
                1.6999000e-01,
                9.9757000e-02,
                9.1742000e-04,
                0.0000000e+00,
            ],
            [
                0.0000000e+00,
                2.9875000e-06,
                1.0790000e-03,
                2.5860000e-02,
                2.0679000e-01,
                3.1677400e-01,
                4.9793000e-02,
            ],
            [
                0.0000000e+00,
                4.2140000e-07,
                2.0543000e-04,
                4.9256000e-03,
                2.4478000e-02,
                2.3876000e-01,
                1.0991000e+00,
            ],
        ],
    ),
    // 6: Water
    (
        [
            1.5920600e-01,
            4.1297000e-01,
            5.9031000e-01,
            5.8435000e-01,
            7.1800000e-01,
            1.2544500e+00,
            2.6503800e+00,
        ],
        [
            6.0102692e-04,
            1.6103900e-05,
            3.3726000e-04,
            1.9406000e-03,
            5.7415630e-03,
            1.5001300e-02,
            3.7240000e-02,
        ],
        [
            0.0000000e+00,
            0.0000000e+00,
            0.0000000e+00,
            0.0000000e+00,
            0.0000000e+00,
            0.0000000e+00,
            0.0000000e+00,
        ],
        [
            0.0000000e+00,
            0.0000000e+00,
            0.0000000e+00,
            0.0000000e+00,
            0.0000000e+00,
            0.0000000e+00,
            0.0000000e+00,
        ],
        [
            [
                4.4477700e-02,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
            ],
            [
                1.1340000e-01,
                2.8233400e-01,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
            ],
            [
                7.2347000e-04,
                1.2994000e-01,
                3.4525600e-01,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
                0.0000000e+00,
            ],
            [
                3.7499000e-06,
                6.2340000e-04,
                2.2457000e-01,
                9.1028400e-02,
                7.1437000e-05,
                0.0000000e+00,
                0.0000000e+00,
            ],
            [
                5.3184000e-08,
                4.8002000e-05,
                1.6999000e-02,
                4.1551000e-01,
                1.3913800e-01,
                2.2157000e-03,
                0.0000000e+00,
            ],
            [
                0.0000000e+00,
                7.4486000e-06,
                2.6443000e-03,
                6.3732000e-02,
                5.1182000e-01,
                6.9991300e-01,
                1.3244000e-01,
            ],
            [
                0.0000000e+00,
                1.0455000e-06,
                5.0344000e-04,
                1.2139000e-02,
                6.1229000e-02,
                5.3732000e-01,
                2.4807000e+00,
            ],
        ],
    ),
];

/// Exact 17x17 MOX assembly pin map:
/// `1 = MOX-4.3%`, `2 = MOX-7.0%`, `3 = MOX-8.7%`, `4 = Guide Tube`, `5 = Fission Chamber`.
const MOX_17X17: [[u8; 17]; 17] = [
    [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1],
    [1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 1],
    [1, 2, 2, 2, 2, 4, 2, 2, 4, 2, 2, 4, 2, 2, 2, 2, 1],
    [1, 2, 2, 4, 2, 3, 3, 3, 3, 3, 3, 3, 2, 4, 2, 2, 1],
    [1, 2, 2, 2, 3, 3, 3, 3, 3, 3, 3, 3, 3, 2, 2, 2, 1],
    [1, 2, 4, 3, 3, 4, 3, 3, 4, 3, 3, 4, 3, 3, 4, 2, 1],
    [1, 2, 2, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 2, 2, 1],
    [1, 2, 2, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 2, 2, 1],
    [1, 2, 4, 3, 3, 4, 3, 3, 5, 3, 3, 4, 3, 3, 4, 2, 1],
    [1, 2, 2, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 2, 2, 1],
    [1, 2, 2, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 2, 2, 1],
    [1, 2, 4, 3, 3, 4, 3, 3, 4, 3, 3, 4, 3, 3, 4, 2, 1],
    [1, 2, 2, 2, 3, 3, 3, 3, 3, 3, 3, 3, 3, 2, 2, 2, 1],
    [1, 2, 2, 4, 2, 3, 3, 3, 3, 3, 3, 3, 2, 4, 2, 2, 1],
    [1, 2, 2, 2, 2, 4, 2, 2, 4, 2, 2, 4, 2, 2, 2, 2, 1],
    [1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 1],
    [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1],
];

// - structures section                                                               - //

/// Summary metrics produced by [`run_c5g7_bench`].
#[derive(Clone, Debug, PartialEq)]
pub struct C5g7BenchSummary {
    /// Converged 2D MOC `k_eff`.
    pub keff: f64,
    /// Published MCNP reference `k_eff` (`1.18655`).
    pub ref_keff: f64,
    /// Reactivity error `(k_eff - ref_keff) * 1e5` `[pcm]`.
    pub delta_k_pcm: f64,
    /// Number of flat-source regions (FSRs).
    pub n_fsr: usize,
    /// Number of cyclic rays traced.
    pub n_rays: usize,
    /// Number of outer power/Anderson iterations.
    pub outer_iters: usize,
    /// Final outer convergence residual.
    pub residual: f64,
    /// Relative assembly power distribution `[UO2_TL, MOX_TR, MOX_BL, UO2_BR]` (mean = 1).
    pub assembly_powers: [f64; 4],
    /// Maximum normalized pin power across the 4 fueled assemblies.
    pub max_pin_power: f64,
    /// Minimum normalized pin power across the 4 fueled assemblies.
    pub min_pin_power: f64,
    /// Wall-clock runtime `[s]`.
    pub wall_time_s: f64,
}

/// Runtime discretization options for [`run_c5g7_bench`].
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct C5g7BenchOpts {
    /// Half-circle azimuthal angles (even, `>= 2`; full circle = `2 * n_azim_half`).
    pub n_azim_half: usize,
    /// Requested ray spacing `[cm]`.
    pub ray_spacing_cm: f64,
    /// Number of concentric fuel rings inside each pin cell (`>= 1`).
    pub fuel_rings: usize,
    /// Outer eigenvalue tolerance.
    pub tol_outer: f64,
    /// Maximum outer iterations.
    pub max_outer: usize,
}

impl Default for C5g7BenchOpts {
    fn default() -> Self {
        Self {
            n_azim_half: 16,
            ray_spacing_cm: 0.04,
            fuel_rings: 3,
            tol_outer: 1.0e-6,
            max_outer: 400,
        }
    }
}

// - functions section                                                                - //

fn build_c5g7_xs() -> CliResult<MacroXsField> {
    let mut states = Vec::with_capacity(C5G7_MATERIALS.len());
    for (sig_t, sig_a, nu_sig_f, chi, sig_s0) in &C5G7_MATERIALS {
        let mut st = MacroXsState::zeros(C5G7_GROUPS, 0);
        st.sig_t.copy_from_slice(sig_t);
        st.sig_tr.copy_from_slice(sig_t);
        st.sig_t2.copy_from_slice(sig_t);
        for g in 0..C5G7_GROUPS {
            st.d0[g] = 1.0 / (3.0 * sig_t[g]);
            st.d2[g] = 1.0 / (7.0 * sig_t[g]);
        }
        st.sig_a.copy_from_slice(sig_a);
        st.nu_sig_f.copy_from_slice(nu_sig_f);
        st.chi.copy_from_slice(chi);
        st.chi_p.copy_from_slice(chi);
        let mut indptr = Vec::with_capacity(C5G7_GROUPS + 1);
        let mut indices = Vec::new();
        let mut values = Vec::new();
        indptr.push(0_u32);
        for row in sig_s0 {
            for (g_from, &val) in row.iter().enumerate() {
                if val != 0.0 {
                    indices.push(u32::try_from(g_from).unwrap_or(0));
                    values.push(val);
                }
            }
            indptr.push(u32::try_from(indices.len()).unwrap_or(0));
        }
        st.sig_s0 = Arc::new(CsrMatrixF64 {
            n_rows: 7,
            n_cols: 7,
            indptr,
            indices,
            values,
        });
        states.push(st);
    }
    let map: Vec<u32> = (0..u32::try_from(C5G7_MATERIALS.len()).unwrap_or(0)).collect();
    Ok(MacroXsField::from_states(map, C5G7_GROUPS, 0, &states)?)
}

fn pin_spec(mat_id: usize, fuel_rings: usize) -> MocPinCellSpec {
    let n_r = fuel_rings.max(1);
    let mut radii = Vec::with_capacity(n_r + 1);
    let mut mats = Vec::with_capacity(n_r + 2);
    let nf = f64::from(u32::try_from(n_r).unwrap_or(1));
    for k in 1..=n_r {
        let kf = f64::from(u32::try_from(k).unwrap_or(1));
        radii.push(C5G7_PIN_RADIUS_CM * (kf / nf).sqrt());
        mats.push(mat_id);
    }
    // Inner moderator ring to resolve thermal self-shielding peak in water gap.
    radii.push(0.60);
    mats.push(6);
    mats.push(6);
    MocPinCellSpec::concentric(C5G7_PITCH_CM, radii, mats)
}

fn build_c5g7_quarter_core(opts: C5g7BenchOpts) -> MocLatticeSpec {
    let n = 51_usize;
    let mut pins = Vec::with_capacity(n * n);
    for iy in 0..n {
        let row_from_top = n - 1 - iy;
        for ix in 0..n {
            let spec = if row_from_top >= 34 || ix >= 34 {
                if row_from_top < 40 && ix < 40 {
                    // Subdivide reflector water near core interface for thermal peak.
                    MocPinCellSpec::concentric(
                        C5G7_PITCH_CM,
                        vec![0.35, 0.54],
                        vec![6, 6, 6],
                    )
                } else {
                    MocPinCellSpec::concentric(C5G7_PITCH_CM, vec![0.45], vec![6, 6])
                }
            } else {
                let ai = row_from_top / 17;
                let aj = ix / 17;
                let pi = row_from_top % 17;
                let pj = ix % 17;
                let code = MOX_17X17[pi][pj];
                let mat_id = match (ai == aj, code) {
                    (_, 4) => 4,
                    (_, 5) => 5,
                    (true, _) => 0,
                    (false, 1) => 1,
                    (false, 2) => 2,
                    (false, _) => 3,
                };
                pin_spec(mat_id, opts.fuel_rings)
            };
            pins.push(spec);
        }
    }
    MocLatticeSpec {
        nx: n,
        ny: n,
        pitch: C5G7_PITCH_CM,
        pins,
        n_azim_half: opts.n_azim_half,
        ray_spacing_req: opts.ray_spacing_cm,
        reflective: true,
    }
}

/// Runs the exact OECD/NEA C5G7 2D quarter-core heterogeneous benchmark and writes
/// `c5g7_summary.csv` into `out_dir`.
///
/// # Errors
/// Returns [`CliError`](crate::error::CliError) if tracing, XS setup, solve, or IO fails.
pub fn run_c5g7_bench(
    out_dir: &Path,
    opts: C5g7BenchOpts,
) -> CliResult<C5g7BenchSummary> {
    fs::create_dir_all(out_dir)?;
    let t0 = Instant::now();
    let xs = build_c5g7_xs()?;
    let spec = build_c5g7_quarter_core(opts);
    let trace = build_cyclic_ray_trace_with_options(
        &spec,
        [
            MocSideBc::Reflective,
            MocSideBc::Vacuum,
            MocSideBc::Vacuum,
            MocSideBc::Reflective,
        ],
        true,
    )?;
    let cfg = MocSolverConfig {
        max_outer: opts.max_outer,
        max_inner: 20,
        tol_outer: opts.tol_outer,
        tol_inner: opts.tol_outer * 0.1,
        anderson_depth: 5,
        ..MocSolverConfig::default()
    };
    let sol = Moc2dSolver::new(&trace, cfg).solve_eigenvalue(&xs, None)?;
    let wall_time_s = t0.elapsed().as_secs_f64();

    let delta_k_pcm = (sol.keff - C5G7_REF_KEFF) * 1.0e5;

    let mut asm_raw = [0.0_f64; 4];
    let mut pin_min = f64::INFINITY;
    let mut pin_max = 0.0_f64;
    let n = 51_usize;
    for (p_idx, &pw) in sol.pin_powers.iter().enumerate() {
        let iy = p_idx / n;
        let ix = p_idx % n;
        let row_from_top = n - 1 - iy;
        if row_from_top < 34 && ix < 34 {
            let ai = row_from_top / 17;
            let aj = ix / 17;
            let code = MOX_17X17[row_from_top % 17][ix % 17];
            if code != 4 && code != 5 {
                asm_raw[ai * 2 + aj] += pw;
                if pw > 0.0 {
                    pin_min = pin_min.min(pw);
                    pin_max = pin_max.max(pw);
                }
            }
        }
    }
    let asm_mean = asm_raw.iter().sum::<f64>() * 0.25;
    let assembly_powers = if asm_mean > 0.0 {
        [
            asm_raw[0] / asm_mean,
            asm_raw[1] / asm_mean,
            asm_raw[2] / asm_mean,
            asm_raw[3] / asm_mean,
        ]
    } else {
        [0.0; 4]
    };

    let mut csv = String::with_capacity(512);
    csv.push_str(
        "keff,ref_keff,ref_sigma,delta_k_pcm,n_fsr,n_rays,outer_iters,residual,\
         p_uo2_tl,p_mox_tr,p_mox_bl,p_uo2_br,min_pin,max_pin,wall_time_s\n",
    );
    let _ = writeln!(
        csv,
        "{:.6},{:.6},{:.6},{:+.2},{},{},{},{:.3e},\
         {:.5},{:.5},{:.5},{:.5},{:.5},{:.5},{:.3}",
        sol.keff,
        C5G7_REF_KEFF,
        C5G7_REF_SIGMA,
        delta_k_pcm,
        trace.n_fsr,
        trace.rays.len(),
        sol.outer_iters,
        sol.residual,
        assembly_powers[0],
        assembly_powers[1],
        assembly_powers[2],
        assembly_powers[3],
        pin_min,
        pin_max,
        wall_time_s,
    );
    fs::write(out_dir.join("c5g7_summary.csv"), csv)?;

    Ok(C5g7BenchSummary {
        keff: sol.keff,
        ref_keff: C5G7_REF_KEFF,
        delta_k_pcm,
        n_fsr: trace.n_fsr,
        n_rays: trace.rays.len(),
        outer_iters: sol.outer_iters,
        residual: sol.residual,
        assembly_powers,
        max_pin_power: pin_max,
        min_pin_power: if pin_min.is_finite() { pin_min } else { 0.0 },
        wall_time_s,
    })
}

/// Dispatches `atome-cli c5g7-bench <out_dir> [--fast]`.
pub(crate) fn dispatch_c5g7_bench(args: &[String]) -> ExitCode {
    let Some(dir) = args.get(2) else {
        eprintln!("usage: atome-cli c5g7-bench <out_dir> [--fast]");
        return ExitCode::from(2);
    };
    let fast = args.iter().skip(3).any(|a| a == "--fast");
    let opts = if fast {
        C5g7BenchOpts {
            n_azim_half: 8,
            ray_spacing_cm: 0.08,
            fuel_rings: 2,
            tol_outer: 1.0e-5,
            max_outer: 300,
        }
    } else {
        C5g7BenchOpts::default()
    };
    match run_c5g7_bench(Path::new(dir), opts) {
        Ok(s) => {
            println!(
                "c5g7-bench ok: k_eff={:.6} (ref={:.5}, dk={:+.2} pcm) \
                 fsr={} rays={} iters={} asm=[{:.4},{:.4},{:.4},{:.4}] ({:.2}s)",
                s.keff,
                s.ref_keff,
                s.delta_k_pcm,
                s.n_fsr,
                s.n_rays,
                s.outer_iters,
                s.assembly_powers[0],
                s.assembly_powers[1],
                s.assembly_powers[2],
                s.assembly_powers[3],
                s.wall_time_s,
            );
            ExitCode::SUCCESS
        }
        Err(err) => {
            tracing::error!(cmd = "c5g7-bench", error = %err, "command failed");
            err.exit_code()
        }
    }
}
