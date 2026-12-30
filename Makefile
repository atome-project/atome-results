# SPDX-License-Identifier: MIT
ROOT_DIR          := $(CURDIR)
ATOME_ORG_DIR     ?= $(abspath $(ROOT_DIR)/..)
ATOME_CORE_DIR    ?= $(ATOME_ORG_DIR)/atome-core
ATOME_NUCLEAR_DIR ?= $(ATOME_ORG_DIR)/atome-nuclear
ATOME_NDGEN_DIR   ?= $(ATOME_ORG_DIR)/atome-ndgen
BENCH_DIR         := $(ROOT_DIR)/runners/sfr-bench
BENCH_MANIFEST    := $(BENCH_DIR)/Cargo.toml
CORE_MAP_DIR      := $(ROOT_DIR)/studies/nuclear/sfr/superphenix/core_map
EXPORT_DIR        := $(ROOT_DIR)/export
OUT_DIR           ?= $(EXPORT_DIR)
ORACLE_DIR        ?= $(HOME)/.cache/atome/cpu_oracle
PTX_CACHE_DIR     ?= $(HOME)/.cache/atome/ptx_cache
GPU_RESULTS_DIR   ?= $(ROOT_DIR)/benchmarks/results_gpu
GPU_SLOT          ?= auto
TEST_GPU_SLOT     ?= $(GPU_SLOT)
GPU_PRECISION     ?= ultra
PRECISION         ?= standard
GPU_PHASE         ?= all
GPU_DEVICE        ?= 0
FAST              ?= 0
FULL_117K         ?= 0
BUNDLE            ?=
OPENMC_DIR        ?=
CUTOUT_CLUSTER    ?= ring4
BEPU_STAGES       ?= scurve,steady,transient
BEPU_LANES        ?= 18
BEPU_REPLICAS     ?= 93
G4_REGIME         ?= both
G4_REPLICAS       ?= 93
G4_LANES          ?=
M8C_REPORT_STAGES ?=
M8C_REPORT_REPLICAS ?=
SPX_PRESETS       ?= cmp,c1d,nominal
DEP_SOLVER         ?= nem
DEP_CYCLES         ?=
DEP_STEPS          ?=
DEP_EFPD           ?=
DEP_NUCLIDES       ?=
SUBDIVISION        ?=
NZ                 ?=
NEM_TOL            ?=
TRANS_SCENARIO     ?=
TRANS_T_END        ?=
SPX_PRESET         ?=
ORACLE             ?=
ORACLE_INPUT       ?=
NATIVE_BUNDLE      ?=
NJOY_BUNDLE        ?=
PARITY_THRESHOLD_PCM ?=
CLI_FEATURES      ?= $(if $(filter Darwin,$(shell uname -s)),,--no-default-features)
KEEP_AWAKE        := $(if $(shell command -v caffeinate 2>/dev/null),caffeinate -i,)

ABS_OUT_DIR         := $(abspath $(OUT_DIR))
ABS_ORACLE_DIR      := $(abspath $(ORACLE_DIR))
ABS_PTX_CACHE_DIR   := $(abspath $(PTX_CACHE_DIR))
ABS_GPU_RESULTS_DIR := $(abspath $(GPU_RESULTS_DIR))
ABS_BUNDLE          := $(if $(BUNDLE),$(abspath $(BUNDLE)),)
ABS_OPENMC_DIR      := $(if $(OPENMC_DIR),$(abspath $(OPENMC_DIR)),)

COMMON_PREC_OVERRIDES := \
	$(if $(filter 1 true yes,$(FAST)),--fast,) \
	$(if $(filter 1 true yes,$(FULL_117K)),--full-117k,)
PRECISION_ARGS     := --precision "$(PRECISION)" $(COMMON_PREC_OVERRIDES)
GPU_PRECISION_ARGS := --precision "$(GPU_PRECISION)" $(COMMON_PREC_OVERRIDES)
GPU_KERNELS_FLAGS  := $(GPU_PRECISION_ARGS) $(if $(ABS_BUNDLE),--bundle "$(ABS_BUNDLE)",) --device "$(GPU_DEVICE)"

BENCH_RUN      := RUSTFLAGS="-C target-cpu=native $${RUSTFLAGS:-}" cargo run --release --manifest-path "$(BENCH_MANIFEST)" $(CLI_FEATURES) --locked --
CUDA_RUN       := RUSTFLAGS="-C target-cpu=native $${RUSTFLAGS:-}" ATOME_PTX_CACHE_DIR="$(ABS_PTX_CACHE_DIR)" cargo run --release --manifest-path "$(BENCH_MANIFEST)" --no-default-features --features cuda --locked --
CUDA_RUN_AWAKE := RUSTFLAGS="-C target-cpu=native $${RUSTFLAGS:-}" ATOME_PTX_CACHE_DIR="$(ABS_PTX_CACHE_DIR)" $(KEEP_AWAKE) cargo run --release --manifest-path "$(BENCH_MANIFEST)" --no-default-features --features cuda --locked --

.PHONY: help fmt fmt-check clippy doc-check cuda-check test test-cross-language deny machete \
	scorecard check-all docs docs-superphenix docs-bench docs-guide docs-studies docs-astro docs-m35 check-spx-model \
	check-njoy-free-parity lattice-burnup-study multilib-glls-study oracle-dashboard \
	c5g7-bench thermal-depletion-study emit-openmc-pwr spx-het-sph \
	release-cpu release-cuda core-map dump-oracle \
	cuda-probe cuda-test-gpu cuda-verify-oracle gpu-kernels-bench \
	bepu-bench bepu-bench-gpu bepu-hero-gpu pin-cutout-bench-gpu spx-ce-bench-gpu \
	deplete-3d-bench-gpu transient-3d-bench-gpu report-assets-gpu pack-gpu-results prune-results

help:
	@echo "atome-results Makefile targets (13 crates, 14 Typst PDFs):"
	@echo "  fmt                    Format all Rust workspace sources (cargo fmt --all)"
	@echo "  fmt-check              Check Rust formatting and 90-col SPDX/banner style rules"
	@echo "  clippy                 Workspace clippy with -D warnings (all 11 crates)"
	@echo "  doc-check              Build workspace rustdoc with -D warnings (all 11 crates)"
	@echo "  cuda-check             Feature-gated CUDA compile check for atome-sfr-bench"
	@echo "  test                   Run all workspace unit/doc/prototype tests + all nuclear & astro study binaries"
	@echo "  test-cross-language    Run 6 OxCaml<->Rust cross_language tests (requires sibling atome-ndgen)"
	@echo "  deny                   Check advisories, bans, licenses, and sources (cargo-deny)"
	@echo "  machete                Check for unused dependencies (cargo-machete)"
	@echo "  scorecard              Run scripts/check_validation_scorecard.sh"
	@echo "  docs                   Compile all 14 Typst PDFs into export/ (0 warnings)"
	@echo "  docs-superphenix       Compile Superphenix monograph -> export/main_superphenix.pdf"
	@echo "  docs-bench             Compile cross-hardware GPU benchmark report -> export/main_benchmarks.pdf"
	@echo "  docs-guide             Compile plain-language visual handbook -> export/main_guide.pdf"
	@echo "  docs-studies           Compile astrid, phenix, vera, msre, ebr2, and mc PDFs -> export/"
	@echo "  docs-astro             Compile schwarzschild_bh, kerr_bh, galaxy, and stars PDFs -> export/"
	@echo "  docs-m35               Compile multi-library GLLS assimilation report -> export/main_m35_assimilation.pdf"
	@echo "  check-spx-model        Run studies/nuclear/sfr/superphenix/model against atome-sdk (sfr)"
	@echo "  check-njoy-free-parity Run NJOY-free parity checker (--dry-run unless NATIVE_BUNDLE & NJOY_BUNDLE set)"
	@echo "  lattice-burnup-study   Run native 2D/1D lattice & 180-nuclide multi-cycle burnup study"
	@echo "  multilib-glls-study    Run multi-library C-E & CSR GPT/GLLS assimilation study"
	@echo "  oracle-dashboard       Run dual-oracle (openmc|atome-mc|dual) divergence dashboard"
	@echo "  check-all              Run fmt-check, clippy, doc-check, cuda-check, test, deny, machete, docs"

fmt:
	cargo fmt --all

fmt-check:
	cargo fmt --all -- --check
	./scripts/check_rust_style.sh

clippy:
	cargo clippy --workspace --all-targets --locked -- -D warnings

doc-check:
	RUSTDOCFLAGS="-D warnings" cargo doc --workspace --no-deps --locked

cuda-check:
	cargo check -p atome-sfr-bench --no-default-features --features cuda --locked

test:
	cargo test --workspace --lib --locked
	cargo test --workspace --doc --locked
	cargo test -p atome-sfr-bench --test atg_physics_prototype --test jfnk_prototype --locked
	cargo run -p superphenix-model --locked
	cargo run -p astrid-model --locked
	cargo run -p phenix-model --locked
	cargo run -p vera-model --locked
	cargo run -p msre-model --locked
	cargo run -p ebr2-model --locked
	cargo run -p mc-model --locked
	cargo run -p schwarzschild-bh-model --locked
	cargo run -p kerr-bh-model --locked
	cargo run -p galaxy-nbody-model --locked
	cargo run -p stars-model --locked

test-cross-language:
	cargo test -p atome-sfr-bench --test cross_language --locked

deny:
	cargo deny check

machete:
	cargo machete

scorecard:
	./scripts/check_validation_scorecard.sh

check-all: fmt-check clippy doc-check cuda-check test deny machete docs

docs: docs-superphenix docs-bench docs-guide docs-studies docs-astro docs-m35

docs-superphenix:
	mkdir -p export
	typst compile --root . studies/nuclear/sfr/superphenix/report/main_superphenix.typ export/main_superphenix.pdf

docs-bench:
	mkdir -p export
	typst compile --root . benchmarks/main_benchmarks.typ export/main_benchmarks.pdf

docs-guide:
	mkdir -p export
	typst compile --root . guide/main_guide.typ export/main_guide.pdf

docs-studies:
	mkdir -p export
	typst compile --root . studies/nuclear/sfr/astrid/report/main_astrid.typ export/main_astrid.pdf
	typst compile --root . studies/nuclear/sfr/phenix/report/main_phenix.typ export/main_phenix.pdf
	typst compile --root . studies/nuclear/pwr/vera/report/main_vera.typ export/main_vera.pdf
	typst compile --root . studies/nuclear/msr/msre/report/main_msre.typ export/main_msre.pdf
	typst compile --root . studies/nuclear/sfr/ebr2/report/main_ebr2.typ export/main_ebr2.pdf
	typst compile --root . studies/nuclear/mc/report/main_mc.typ export/main_mc.pdf

docs-astro:
	mkdir -p export
	typst compile --root . studies/astro/black_hole/schwarzschild/report/main_schwarzschild_bh.typ export/main_schwarzschild_bh.pdf
	typst compile --root . studies/astro/black_hole/kerr/report/main_kerr_bh.typ export/main_kerr_bh.pdf
	typst compile --root . studies/astro/galaxy/report/main_galaxy.typ export/main_galaxy.pdf
	typst compile --root . studies/astro/stars/report/main_stars.typ export/main_stars.pdf

docs-m35:
	mkdir -p export
	typst compile --root . benchmarks/main_m35_assimilation.typ export/main_m35_assimilation.pdf

check-spx-model:
	cargo run -p superphenix-model --locked

check-njoy-free-parity:
	./scripts/check_njoy_free_parity.sh \
		$(if $(and $(NATIVE_BUNDLE),$(NJOY_BUNDLE)),--native-bundle "$(NATIVE_BUNDLE)" --njoy-bundle "$(NJOY_BUNDLE)",--dry-run) \
		$(if $(PARITY_THRESHOLD_PCM),--threshold-pcm "$(PARITY_THRESHOLD_PCM)",) \
		--out-dir "$(ABS_OUT_DIR)/njoy_free_parity"

lattice-burnup-study:
	$(BENCH_RUN) lattice-burnup-study "$(ABS_OUT_DIR)/lattice_burnup_study" \
		$(if $(DEP_CYCLES),--cycles "$(DEP_CYCLES)",)

c5g7-bench:
	$(BENCH_RUN) c5g7-bench "$(ABS_OUT_DIR)/c5g7" $(if $(filter 1 true yes,$(FAST)),--fast,)

thermal-depletion-study:
	$(BENCH_RUN) thermal-depletion-study "$(ABS_OUT_DIR)/thermal_depletion_study"

emit-openmc-pwr:
	$(BENCH_RUN) emit-openmc-pwr "$(ABS_OUT_DIR)/openmc_pwr_decks"

spx-het-sph:
	$(BENCH_RUN) spx-het-sph "$(ABS_OUT_DIR)/spx_het_sph"

multilib-glls-study:
	$(BENCH_RUN) multilib-glls-study "$(ABS_OUT_DIR)/multilib_glls_study"

oracle-dashboard:
	$(BENCH_RUN) oracle-dashboard "$(ABS_OUT_DIR)/oracle_dashboard" \
		$(if $(ORACLE),--oracle "$(ORACLE)",) \
		$(if $(ORACLE_INPUT),--input "$(ORACLE_INPUT)",)

release-cpu:
	RUSTFLAGS="-C target-cpu=native $${RUSTFLAGS:-}" cargo build --release --manifest-path "$(BENCH_MANIFEST)" $(CLI_FEATURES) --locked

release-cuda:
	RUSTFLAGS="-C target-cpu=native $${RUSTFLAGS:-}" cargo build --release --manifest-path "$(BENCH_MANIFEST)" --no-default-features --features cuda --locked

core-map:
	@if [ ! -f "$(CORE_MAP_DIR)/superphenix_919.json" ] || [ ! -f "$(CORE_MAP_DIR)/superphenix_919_nominal.json" ] || [ ! -f "$(CORE_MAP_DIR)/superphenix_919_c1d.json" ]; then \
		mkdir -p "$(CORE_MAP_DIR)"; \
		$(BENCH_RUN) emit-core-map "$(CORE_MAP_DIR)/superphenix_919.json" --preset cmp; \
		$(BENCH_RUN) emit-core-map "$(CORE_MAP_DIR)/superphenix_919_nominal.json" --preset nominal; \
		$(BENCH_RUN) emit-core-map "$(CORE_MAP_DIR)/superphenix_919_c1d.json" --preset c1d; \
	fi

dump-oracle: core-map
	mkdir -p "$(ABS_ORACLE_DIR)"
	$(BENCH_RUN) dump-oracle "$(ABS_ORACLE_DIR)" $(if $(filter 1 true yes,$(FAST)),--fast,)

cuda-probe:
	$(CUDA_RUN) cuda-probe

cuda-test-gpu:
	$(KEEP_AWAKE) "$(ATOME_NUCLEAR_DIR)/scripts/gpu_bench" "$(TEST_GPU_SLOT)" --mode tests

cuda-verify-oracle:
	mkdir -p "$(ABS_PTX_CACHE_DIR)"
	$(CUDA_RUN) cuda-verify-oracle "$(ABS_ORACLE_DIR)" --ptx-cache "$(ABS_PTX_CACHE_DIR)" $(if $(ABS_BUNDLE),--bundle "$(ABS_BUNDLE)",) --out "$(ABS_OUT_DIR)/cuda_oracle"

gpu-kernels-bench:
	mkdir -p "$(ABS_PTX_CACHE_DIR)"
	$(CUDA_RUN) gpu-kernels-bench "$(ABS_OUT_DIR)/m8b_bench" --oracle-dir "$(ABS_ORACLE_DIR)" --ptx-cache "$(ABS_PTX_CACHE_DIR)" $(GPU_KERNELS_FLAGS)

bepu-bench:
	$(KEEP_AWAKE) $(BENCH_RUN) bepu-bench "$(ABS_OUT_DIR)/m8c_bench" --backend cpu --stages "$(BEPU_STAGES)" --lanes "$(BEPU_LANES)" --replicas "$(BEPU_REPLICAS)" $(PRECISION_ARGS) $(if $(ABS_BUNDLE),--bundle "$(ABS_BUNDLE)",)

bepu-bench-gpu:
	mkdir -p "$(ABS_PTX_CACHE_DIR)"
	$(CUDA_RUN_AWAKE) bepu-bench "$(ABS_OUT_DIR)/m8c_bench_gpu" --backend gpu --stages "$(BEPU_STAGES)" --lanes "$(BEPU_LANES)" --replicas "$(BEPU_REPLICAS)" $(GPU_PRECISION_ARGS) $(if $(ABS_BUNDLE),--bundle "$(ABS_BUNDLE)",)

bepu-hero-gpu:
	mkdir -p "$(ABS_PTX_CACHE_DIR)"
	$(CUDA_RUN_AWAKE) bepu-hero "$(ABS_OUT_DIR)/m8c_g4_hero_gpu" --regime "$(G4_REGIME)" --replicas "$(G4_REPLICAS)" $(if $(G4_LANES),--lanes "$(G4_LANES)",) --backend gpu --device "$(GPU_DEVICE)" --ptx-cache "$(ABS_PTX_CACHE_DIR)" --strict-g4 $(GPU_PRECISION_ARGS) $(if $(ABS_BUNDLE),--bundle "$(ABS_BUNDLE)",)

pin-cutout-bench-gpu: core-map
	mkdir -p "$(ABS_PTX_CACHE_DIR)"
	$(CUDA_RUN_AWAKE) pin-cutout-bench "$(ABS_OUT_DIR)/m9_bench" --cluster "$(CUTOUT_CLUSTER)" --backend gpu --device "$(GPU_DEVICE)" $(GPU_PRECISION_ARGS) $(if $(ABS_BUNDLE),--bundle "$(ABS_BUNDLE)",)

spx-ce-bench-gpu: core-map
	mkdir -p "$(ABS_PTX_CACHE_DIR)"
	$(CUDA_RUN_AWAKE) spx-ce-bench "$(ABS_OUT_DIR)/spx_ce_bench" \
		--presets "$(SPX_PRESETS)" --backend gpu --device "$(GPU_DEVICE)" --ptx-cache "$(ABS_PTX_CACHE_DIR)" $(GPU_PRECISION_ARGS) \
		$(if $(ABS_BUNDLE),--bundle "$(ABS_BUNDLE)",) \
		$(if $(ABS_OPENMC_DIR),--openmc-dir "$(ABS_OPENMC_DIR)",)

deplete-3d-bench-gpu: core-map
	mkdir -p "$(ABS_PTX_CACHE_DIR)"
	$(CUDA_RUN_AWAKE) deplete-3d-bench "$(ABS_OUT_DIR)/deplete_3d_bench_gpu" --backend gpu \
		--ptx-cache "$(ABS_PTX_CACHE_DIR)" \
		$(if $(ABS_BUNDLE),--bundle "$(ABS_BUNDLE)",) \
		$(if $(SPX_PRESET),--preset "$(SPX_PRESET)",) \
		$(if $(SUBDIVISION),--subdivision "$(SUBDIVISION)",) \
		$(if $(NZ),--nz "$(NZ)",) \
		$(if $(DEP_STEPS),--steps "$(DEP_STEPS)",) \
		$(if $(DEP_EFPD),--efpd "$(DEP_EFPD)",) \
		$(if $(DEP_NUCLIDES),--nuclides "$(DEP_NUCLIDES)",) \
		$(if $(DEP_SOLVER),--solver "$(DEP_SOLVER)",) \
		$(if $(filter precision basic,$(NEM_TOL)),--tol "$(NEM_TOL)",) \
		$(if $(filter 1 true yes,$(FAST)),--fast,)

transient-3d-bench-gpu: core-map
	mkdir -p "$(ABS_PTX_CACHE_DIR)"
	$(CUDA_RUN_AWAKE) transient-3d-bench "$(ABS_OUT_DIR)/transient_3d_bench_gpu" --backend gpu \
		--ptx-cache "$(ABS_PTX_CACHE_DIR)" \
		$(if $(ABS_BUNDLE),--bundle "$(ABS_BUNDLE)",) \
		$(if $(SPX_PRESET),--preset "$(SPX_PRESET)",) \
		$(if $(TRANS_SCENARIO),--scenario "$(TRANS_SCENARIO)",) \
		$(if $(TRANS_T_END),--t-end "$(TRANS_T_END)",) \
		$(if $(filter 1 true yes,$(FAST)),--fast,)

report-assets-gpu:
	mkdir -p "$(ABS_PTX_CACHE_DIR)" "$(ABS_GPU_RESULTS_DIR)/$(GPU_SLOT)"
	$(CUDA_RUN_AWAKE) report-assets-gpu "$(ABS_GPU_RESULTS_DIR)/$(GPU_SLOT)" \
		$(if $(ORACLE_DIR),--oracle-dir "$(ABS_ORACLE_DIR)",) \
		--ptx-cache "$(ABS_PTX_CACHE_DIR)" --device "$(GPU_DEVICE)" \
		$(if $(ABS_BUNDLE),--bundle "$(ABS_BUNDLE)",) \
		$(GPU_PRECISION_ARGS) \
		$(if $(filter-out all,$(GPU_PHASE)),--phase "$(GPU_PHASE)",) \
		$(if $(M8C_REPORT_STAGES),--m8c-stages "$(M8C_REPORT_STAGES)",) \
		$(if $(M8C_REPORT_REPLICAS),--m8c-replicas "$(M8C_REPORT_REPLICAS)",)

prune-results:
	"$(ROOT_DIR)/scripts/prune_results.sh"

pack-gpu-results:
	mkdir -p "$(EXPORT_DIR)"
	"$(ROOT_DIR)/scripts/prune_results.sh" --gpu-slot "$(ABS_GPU_RESULTS_DIR)/$(GPU_SLOT)"
	COPYFILE_DISABLE=1 tar -czf "$(EXPORT_DIR)/atome_gpu_$(GPU_SLOT).tar.gz" -C "$(ABS_GPU_RESULTS_DIR)" "$(GPU_SLOT)"
	@printf "Packed %s -> export/atome_gpu_%s.tar.gz\n" "$(GPU_RESULTS_DIR)/$(GPU_SLOT)" "$(GPU_SLOT)"
