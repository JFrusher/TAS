# Phase 3 plan — Metrics, phase-space sweeps & scaling analysis (DRAFT)

**Status:** Claude draft, 2026-12-02, for researcher review. Nothing here is decided unless marked
"Decision". Scope from SPEC §6 Phase 3 (metrics, `run_phase_sweep`, phase diagram, scaling collapse),
plus the items deferred from Phase 2. Same rules as Phase 2: literature basis first, then code, unit
test, science test where physics changes; recorded runs only through `experiments/`.

## 3.0 Carry-over fixes (before any sweep)
- [ ] **Domain size.** Run 43 reached the y = Ly edge at 1061 h (`project_cells_to_grid:outside`): a 6 mm
  domain is too small for vascular growth to 1200 h. Options: (a) larger domain (8–10 mm; cost grows with
  Nx·Ny, run 40 took 2.5 h at 300²); (b) keep 6 mm and treat edge contact as a censored end point.
  **Decision needed.**
- [ ] **Late size from cells and A_closed, not the hole-filled D** (runs 39, D10): D includes sealed bays.
  Add the seal-flicker filter (run 34: a channel at the closing width seals and unseals on alternate
  steps), e.g. a time filter or hysteresis on the enclosed mask.
- [ ] **VEGF uptake by tip cells** (deferred in 2.9; SPEC §2.4 lists it): needs a second vessel map in
  `step_vegf_pde`. Literature basis: [Owen2009] VEGF consumption by vessels.
- [ ] **O2 release sensitivity.** The source is binary per node (|Q| > Q_perfused), so one pruned bridge
  switches a whole region off, and that drives the boom–bust (D13). A sensitivity check with a graded
  source (by flow or haematocrit) shows whether the boom–bust is robust to this modelling choice.
  Literature basis to find first.
- [ ] **Shed-cell and mode-phase observables** in `src/metrics` (open task from Phase 1).

## 3.1 Metrics (`src/metrics/`)
- [ ] `classify_switch_regime.m` (SPEC §5.2). Proposed measures from Phase 2: restart time by cell count
  (D12: first time cells exceed 1.5× the count at the plateau reference); boom–bust count by D13 (waves
  and crashes) as the measurable form of "cyclic sprout-and-prune oscillations" in `ABORTED_OSCILLATORY`;
  size thresholds on cells / A_closed (3.0), not R_eff from the hole-filled area.
- [ ] `compute_dimensionless_groups.m` (SPEC §5.1). Da_O2 and Π_σ are well defined. **Π_VEGF is not:** its
  formula divides by v_thresh, which is 0 in the defaults (the saturating rate needs no threshold). The
  sprouting rate during dormancy is dt·p_sprout·v/K_v, so only p_sprout/K_v matters (researcher decision
  2026-12-01: p_sprout/K_v is a phase-diagram axis). Proposal: redefine Π_VEGF around p_sprout/K_v.
  **Decision needed.** Unit tests against hand values; science test that groups are invariant under a
  consistent unit rescaling.

## 3.2 Sweep driver (`experiments/run_phase_sweep.m`)
- [ ] Seeded grid over the chosen axes, three seeds per point, each run recorded through
  `run_snapshot_series` (one manifest, log row and report per run). Candidate axes, all already labelled
  `[Assumed — Phase Sweep Range]`:
  - p_sprout/K_v (decided 2026-12-01);
  - σ_collapse 2–8 kPa (Π_σ);
  - γ_tension 3e-5 to 3.7e-4 mm³/h (D4);
  - k_branch 0.01–0.2 /h, χ_tip, τ_void (secondary).
- [ ] **Compute budget.** A dx 20 µm run takes ~2.5 h; 3 axes × 4 levels × 3 seeds = 192 runs ≈ 480 CPU-h
  (~5 days on 4 cores). Octave runs `parfor` serially, so parallelism is across processes. **Decision
  needed:** number of axes and levels.

## 3.3 Analysis (`analysis/`)
- [ ] `plot_phase_diagram.m`: regime per grid point, seed agreement shown.
- [ ] `plot_scaling_collapse.m`: pre-/post-switch growth exponents against the dimensionless groups.
- [ ] Decision registry entries for each sweep (seed statistics as for D1–D13).

## 3.4 Later options (not planned for Phase 3 unless decided)
- Radius adaptation with a [Pries2001]-fitted parameter set; needs the conducted stimulus, which
  [Owen2009] omits (`docs/PHASE2_PLAN.md` 2.11b; module `relax_vessel_network` and tests in place).
- [Owen2009] anastomosis rule (one sprout continues) instead of stopping both tips.
- VEGF in physical units, so a literature K_v transfers.

## 3.5 Phase close
- [ ] Full suite with coverage; EXPERIMENT_LOG entries approved; `dvc push`.
