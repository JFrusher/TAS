# CLAUDE.md — Project Engineering & Scientific Traceability Standard

## 1. Project Identity & Scope
* **Domain:** Hybrid PDE–ABM computational modeling of the tumor angiogenic switch (~1–2 mm avascular-to-vascular transition), emergent growth scaling laws, and parameter phase-space mapping.
* **Primary Language:** **MATLAB** (strictly required for all simulation kernels, solvers, sweep orchestrators, post-processing, and visualization). Do **not** introduce Python, C++, Julia, or external scripts unless explicitly instructed for a specific MEX performance bottleneck.
* **Core Philosophy:** Build a clean, deterministic, mechanistic simulation engine where macroscopic growth regimes and scaling laws emerge from coupled transport, cellular rules, and vascular mechanics—never from hardcoded switch thresholds.

---

## 2. Single-Responsibility Architecture (1-Role Scripts & Functions)
Every `.m` file in this repository must perform **exactly one clearly defined role**. Monolithic scripts combining PDE solving, agent logic, parameter sweeps, and plotting are strictly forbidden.

### Directory Layout & Role Boundaries
* `config/` — Pure parameter constructors (`default_params.m`, `sweep_grid_config.m`). Return structured `params` structs with explicit physical units; zero computation or I/O.
* `src/pde/` — Continuum reaction–diffusion solvers only (e.g., `step_oxygen_pde.m`, `step_vegf_pde.m`). Receive grid states and `params`; return updated fields.
* `src/abm/` — Discrete tumor cell state transitions, proliferation, hypoxia/necrosis rules, and mechanical crowding/solid-stress calculation (e.g., `update_cell_states.m`, `compute_solid_stress.m`).
* `src/vasculature/` — Angiogenic tip-cell sprouting, chemotactic migration, anastomosis/loop detection, vessel perfusion, and stress-induced vessel collapse/pruning (e.g., `step_sprouting.m`, `update_vessel_perfusion.m`).
* `src/engine/` — Time-stepping orchestrators (`run_single_simulation.m`) that couple `pde/`, `abm/`, and `vasculature/` modules cleanly without embedding physics equations directly.
* `src/sweeps/` — Provenance utilities called only by top-level runners (`write_run_manifest.m`, `append_run_log.m`, `get_git_provenance.m`, `hash_params.m`); never called inside the time loop.
* `src/metrics/` — Pure quantitative observable extractors (`compute_growth_metrics.m`, `classify_switch_regime.m`, `compute_dimensionless_groups.m`).
* `experiments/` — Reproducible batch drivers (`run_phase_sweep.m`, `run_sensitivity_sobol.m`) that invoke `src/engine/` across seeded parameter grids and save structured `.mat` outputs to `results/`.
* `analysis/` — Post-processing, figure generation and run reports (`plot_*.m`, `write_run_report.m`, `build_notebook_index.m`, `rebuild_run_records.m`; later `plot_phase_diagram.m`, `plot_scaling_collapse.m`). Read exclusively from `results/`; never re-run physics simulations inside plotting code.
* `tests/` — Verification and sanity-check scripts, split into:
  * `tests/unit/` — One `test_<module>.m` per `src/**/*.m` file, covering every branch and edge case (including each `error()` path).
  * `tests/science/` — Physics / mechanics / angiogenesis / phase-metric checks against analytical limits (`test_krogh_diffusion_limit.m`, `test_mass_conservation.m`, `test_seed_determinism.m`).
  * `tests/helpers/` — Non-test fixtures shared by tests (e.g. reduced-domain params).
  * `tests/run_all_tests.m` — Runs the full suite with line coverage over `src/`.

### Modularity Rules
1. **Functions over scripts:** Prefer parameterized functions with explicit inputs and outputs over workspace-mutating scripts. Only top-level entry points in `experiments/`, `analysis/`, and `tests/` may be runnable scripts, and even they must clear/initialize cleanly without relying on leftover workspace variables.
2. **File length & complexity cap:** Keep each `.m` file concise (ideally **< 150 lines** of executable code). If a function handles more than one distinct physical mechanism or data transformation, split it immediately.
3. **No hidden globals:** Never use `global` variables. Pass state via explicit `state` and `params` structs.

---

## 3. Standardized Citation, Provenance & Linking Header (MANDATORY)
Every `.m` file created or modified **must** begin with the standardized header block below immediately after the function signature (or at line 1 for scripts). Uncited biological rules, numerical schemes, or parameter values are treated as bugs.

```matlab
%% ========================================================================
% FILE:         <relative/path/to/filename.m>
% ROLE:         <Single-sentence description of this file's sole responsibility>
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [CiteKey1] Author(s) (Year). "Title." Journal/Source, Vol(Issue), Pages.
%                DOI: <doi> | Used for: <specific equation, rule, or parameter>
%   - [CiteKey2] ... (or "None — pure numerical utility / orchestration")
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   <files/functions generating inputs or parameters>
%   - Downstream Callers:<files/functions that call or consume this file>
%   - Coupled Modules:   <sibling modules sharing state variables>
%   - Verification Test: <corresponding test file in tests/>
%
% PARAMETERS & UNITS:
%   - <param_name>: <physical meaning> [<SI or biological units, e.g., mm, s, mol/m^3>]
% ========================================================================
```

### Citation & Traceability Rules
1. **Master Bibliography (`CITATION.bib` & `docs/PARAMETER_TABLE.md`):** Every `[CiteKey]` referenced in a file header must have a matching BibTeX entry in `CITATION.bib` and an entry in `docs/PARAMETER_TABLE.md` mapping parameter values to their source paper or dimensionless derivation.
2. **Inline Equation Tagging:** Whenever implementing a biological rule, PDE term, or constitutive threshold in code, append a concise inline comment referencing the exact key and equation number (e.g., `% Ref: [Owen2009], Eq. (4) — VEGF uptake by endothelial cells`).
3. **Link Maintenance:** Whenever you create, rename, or refactor a `.m` file, update the `CODEBASE LINKS` block in both the modified file and its direct upstream/downstream neighbors so graph traceability never drifts.

---

## 4. Numerical Rigor, Units & Reproducibility Standards
* **Explicit Physical Units & Nondimensionalization:** Every parameter in `params` must document its units in comments. Keep dimensional and dimensionless calculations clearly separated (`compute_dimensionless_groups.m`).
* **Deterministic Seeding:** All stochastic processes (sprout initiation, random walk bias, cell division jitter) must take an explicit RNG seed via `rng(params.seed, 'twister')` at simulation start. Identical `params` + `seed` must yield bitwise-identical trajectories.
* **CFL & Stability Guards:** PDE solvers in `src/pde/` must validate time-step stability (e.g., explicit diffusion stability $\Delta t \le \frac{\Delta x^2}{4D}$ in 2D, or use unconditionally stable implicit/ADI schemes) and throw an informative `error()` if violated.
* **Conservation & Non-Negativity:** Enforce non-negativity where physically required (concentrations, cell counts, vessel radii) via proper conservative flux discretization rather than silent `max(0, x)` clipping that hides mass leaks.

---

## 5. Verification & Academic Workflow Rules
1. **Physics First, Features Second:** Before adding new biological complexity, verify baseline behavior against analytical limits in `tests/` (e.g., 1D/radial oxygen diffusion plateau around ~1–2 mm, steady-state VEGF gradients, mass balance).
2. **Result Provenance:** Every `.mat` file saved by `experiments/` must bundle:
   * `results` (metrics, regime classifications, summary trajectories)
   * `params` (complete parameter struct)
   * `meta` (`timestamp`, `matlab_version`, `git_commit_hash`, `rng_seed`, `script_path`) — produced by `src/sweeps/write_run_manifest.m`, which also writes `results/runs/<run_id>/run_manifest.json`; every runner then calls `src/sweeps/append_run_log.m` to add a row to `results/run_log.csv`.
3. **Run records (enforced, see `docs/RUN_RECORDS.md`):**
   * Runs go through `experiments/` runners only. A runner needs a stated hypothesis and committed simulation code (`src/`, `config/`, `experiments/`), and refuses to record if that code changes mid-run. Docs, records, analysis and tests may change meanwhile.
   * A crashing run records itself (`crash_state.mat`, `metrics.status = "crashed"`, error id and message) through the same `experiments/record_run.m` path, then rethrows. Never register a run by hand.
   * Each run writes `results/runs/<run_id>/{run_manifest.json, figures/, REPORT.md}` and one `results/run_log.csv` row, puts its `.mat` data under DVC (OneDrive remote), and rebuilds `docs/NOTEBOOK.md`.
   * Every `run_id` needs a `docs/EXPERIMENT_LOG.md` entry (hypothesis, change, evidence, `Author`, non-pending `Takeaway`). Claude drafts it and the researcher approves.
   * `tests/unit/test_run_records_integrity.m` fails the suite on any missing or inconsistent record, so a phase is not done while it fails.
3. **Publication-Ready Figures:** Scripts in `analysis/` must set explicit font sizes, axis labels with units, colorblind-safe colormaps (`parula`, `viridis`, `cividis`), and export vector/high-DPI outputs (`.pdf` and `.png` at 300+ DPI) without manual GUI tweaking.

---

### Definition of Done (per module)
1. Every new or modified `src/**/*.m` file requires a matching unit test in `tests/unit/` that covers all branches and edge cases.
2. Whenever physics, mechanics, angiogenesis, or phase metrics change, add or update the relevant science checks in `tests/science/`.

### Coverage Gate (per phase)
Before finishing a phase, run the full suite with coverage enabled (`tests/run_all_tests.m`) and report both the pass/fail status and the line-coverage percentage across `src/`.

---

## 6. Instructions for AI Assistants (Claude / LLM Collaborators)
* **Before writing code:** Check `CITATION.bib` and existing module headers to ensure consistent naming, units, and upstream/downstream links.
* **When proposing new mechanisms:** Ask for or state the literature basis first so the `SCIENTIFIC CITATIONS` header is populated accurately—never invent fake DOIs or citations. If a parameter is exploratory/assumed for a phase sweep, label it explicitly as `[Assumed — Phase Sweep Range]` in both the header and `docs/PARAMETER_TABLE.md`.
* **When refactoring:** Preserve 1-role granularity. If a requested feature adds a second responsibility to an existing file, create a new single-role function in the appropriate subdirectory and wire it through `src/engine/`.