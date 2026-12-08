# Phase 3 plan — Metrics, phase-space sweeps & scaling analysis (DRAFT)

**Status:** Claude draft, 2026-12-02; researcher decisions of 2026-12-02 recorded below (marked
"Decision"). Order: 3.0 fixes (O2 radius weighting, domain, metrics) → 3.1 → 3.2 → 3.3. Scope from SPEC §6 Phase 3 (metrics, `run_phase_sweep`, phase diagram, scaling collapse),
plus the items deferred from Phase 2. Same rules as Phase 2: literature basis first, then code, unit
test, science test where physics changes; recorded runs only through `experiments/`.

## 3.0 Carry-over fixes (before any sweep)
- [x] **Domain size.** Done 2026-12-02: Lx = Ly = 8 mm, parents at x = 3 / 5 mm. Run 43 reached the y = Ly edge at 1061 h (`project_cells_to_grid:outside`): a 6 mm
  domain is too small for vascular growth to 1200 h. Options: (a) larger domain (8–10 mm; cost grows with
  Nx·Ny, run 40 took 2.5 h at 300²); (b) keep 6 mm and treat edge contact as a censored end point.
  **Decision (researcher, 2026-12-02): 8 mm domain** (Lx = Ly = 8 mm, 400² at dx 20 µm, ~2× runtime). The
  avascular control (Gate 1) is re-checked once in the 8 mm domain before the sweep.
- [x] **Late size from cells and A_closed, not the hole-filled D** (runs 39, D10): D includes sealed bays.
  Done 2026-12-02: no seal-flicker filter is added. The regime classifier (§3.1) reads cell counts and
  A_closed, which a flickering seal does not change; only the hole-filled R_eff flickers, and it is not a
  classifier input. The band-free plateau needs no code: `compute_dormant_window` with `gate.D_band_mm = [0 Inf]`.
  Originally: add the seal-flicker filter (run 34: a channel at the closing width seals and unseals on alternate
  steps), e.g. a time filter or hysteresis on the enclosed mask.
- [x] **VEGF uptake by tip cells** Done 2026-12-02: VEGF uptake uses every vessel node (blind sprouts and tips included), radius-weighted ([Anderson1998] endothelial uptake); O2 supply uses perfused nodes only. Originally: (deferred in 2.9; SPEC §2.4 lists it): needs a second vessel map in
  `step_vegf_pde`. Literature basis: [Owen2009] VEGF consumption by vessels.
- [x] **O2 release: radius weighting.** Done 2026-12-02 (`compute_vessel_source_map`, weight r_eff/r0_vessel; `tests/science/test_vessel_radius_supply.m`: a 4 µm sprout delivers 0.61× a parent at the default P_c, 0.40× in the transfer-limited limit, both as the line-source solution predicts). Checked 2026-12-02 against [Owen2009] Eq. (5): the vessel source is
  2πR·P_c·(C_blood − C) with C_blood ∝ haematocrit, and a vessel with zero flow has zero haematocrit and
  "cannot deliver oxygen" (p. 694); haematocrit splits symmetrically, so every flowing vessel has H_in. So
  Owen's source is also on/off by flow: our binary switch, and the boom–bust it drives (D13), is faithful.
  The difference is the 2πR factor: `compute_vessel_source_map` gives every flowing node the same P_c, so a
  4 µm sprout supplies as much as a 10 µm parent (Owen: 0.4×). Candidate fix: weight the map by r_eff/r0_vessel
  (parents unchanged). Changes O2 supply, so it needs a science test and reruns.
  **Decision (researcher, 2026-12-02): fix it first**, before the sweeps: weight by r_eff/r0_vessel, add a
  science test, then rerun the angiogenesis seeds once to see whether the switch (D12) and boom–bust (D13)
  change.
- [x] **Shed-cell and mode-phase observables** in `src/metrics` (open task from Phase 1). Done 2026-12-02:
  every history sample (12 h) now carries `N_shed` (cells outside the largest enclosed body), `edge_modes`
  (A_2..A_13 from `compute_edge_modes`) and the cumulative event counts `n_born`, `n_died`, `n_removed`
  (counted in `step_simulation`, kept in `state.counts`).

## 3.1 Metrics (`src/metrics/`)
- [x] `classify_switch_regime.m` (SPEC §5.2). Done 2026-12-02 with the RESEARCH_PLAN 4.4 rules and an added
  `AVASCULAR_RESTART` label (restart without perfused sprouts); thresholds in `params.regime`. Originally: Proposed measures from Phase 2: restart time by cell count
  (D12: first time cells exceed 1.5× the count at the plateau reference); boom–bust count by D13 (waves
  and crashes) as the measurable form of "cyclic sprout-and-prune oscillations" in `ABORTED_OSCILLATORY`;
  size thresholds on cells / A_closed (3.0), not R_eff from the hole-filled area.
- [x] `compute_dimensionless_groups.m` (SPEC §5.1). Done 2026-12-02: Da_O2, Π_VEGF, Π_σ, ℓ_O2, ℓ_V; SPEC §5.1
  amended; unit-rescaling science test. Originally: Da_O2 and Π_σ are well defined. **Π_VEGF is not:** its
  formula divides by v_thresh, which is 0 in the defaults (the saturating rate needs no threshold). The
  sprouting rate during dormancy is dt·p_sprout·v/K_v, so only p_sprout/K_v matters (researcher decision
  2026-12-01: p_sprout/K_v is a phase-diagram axis). **Decision (researcher, 2026-12-02): Π_VEGF is based on
  p_sprout/K_v**: Π_VEGF = (p_sprout/K_v)·(VEGF at the parent vessels per unit secretion)·T_cycle, the expected
  sprouts per cell cycle at the vessels. SPEC §5.1 to be updated with the definition. Unit tests against hand values; science test that groups are invariant under a
  consistent unit rescaling.

## 3.2 Sweep driver (`experiments/run_phase_sweep.m`)
- [x] **Runner done 2026-12-02:** `experiments/run_phase_sweep.m` runs a job list as parallel worker processes
  (`run_sweep_job.m`, 1 BLAS thread each), re-entrant after a restart, with `record_run` holding
  `results/.record.lock`; `tests/science/test_phase_sweep_parallel.m`. The grid itself (`config/sweep_grid_config.m`)
  waits for the baseline (gap levels need the 8 mm plateau radius). Originally: Seeded grid over the chosen axes, three seeds per point, each run recorded through
  `run_snapshot_series` (one manifest, log row and report per run). Candidate axes, all already labelled
  `[Assumed — Phase Sweep Range]`:
  - p_sprout/K_v (decided 2026-12-01);
  - σ_collapse 2–8 kPa (Π_σ);
  - γ_tension 3e-5 to 3.7e-4 mm³/h (D4);
  - k_branch 0.01–0.2 /h, χ_tip, τ_void (secondary).
- [ ] **Compute budget.** A dx 20 µm run takes ~2.5 h; 3 axes × 4 levels × 3 seeds = 192 runs ≈ 480 CPU-h
  (~5 days on 4 cores). Octave runs `parfor` serially, so parallelism is across processes.
  **Decision (researcher, 2026-12-02): first sweep 2 axes × 4 levels × 3 seeds = 48 runs**, axes p_sprout/K_v
  and σ_collapse (Π_σ); ~5 h per run at 8 mm, ~60 h on 4 cores. Extend (γ, finer levels) once the first
  phase diagram shows where the boundaries are.

## 3.3 Analysis (`analysis/`)
- [ ] `plot_phase_diagram.m`: regime per grid point, seed agreement shown.
- [ ] `plot_scaling_collapse.m`: pre-/post-switch growth exponents against the dimensionless groups.
- [ ] Decision registry entries for each sweep (seed statistics as for D1–D13).

## 3.4 Later options (not planned for Phase 3 unless decided)
- Radius adaptation with a [Pries2001]-fitted parameter set; needs the conducted stimulus, which
  [Owen2009] omits (`docs/PHASE2_PLAN.md` 2.11b; module `relax_vessel_network` and tests in place).
  **Dropped (researcher decision 2026-12-02):** needs intravascular PO2, which the model lacks; reasons in
  `docs/RESEARCH_PLAN.md` 1.2.
- [Owen2009] anastomosis rule (one sprout continues) instead of stopping both tips.
- VEGF in physical units, so a literature K_v transfers.

## 3.5 Phase close
- [ ] Full suite with coverage; EXPERIMENT_LOG entries approved; `dvc push`.
