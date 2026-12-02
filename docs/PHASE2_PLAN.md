# Phase 2 plan — Dynamic vascular network & mechano-perfusion coupling

Atomic steps, in order. Each step: literature basis first (CITATION.bib + PARAMETER_TABLE row, or
`[Assumed — Phase Sweep Range]`), then code, unit test, and a science test where physics changes.
A step is done when its test passes and the change is committed. Recorded runs only through `experiments/`.

Already in place from Phase 1: `step_vegf_pde.m` (backward Euler), vessel graph with parent vessels
(`init_host_vessels.m`), `compute_vessel_source_map.m` (parent vessels only), `params.vasc.p_sprout = 0`.

## 2.0 Carry-over fixes (long runs need them; see EXPERIMENT_LOG run 28, decisions D5, D6)
- [x] 2.0a Closing in physical units in `compute_tumor_masks`: square half-width 2·r_cell (`[Assumed]`, derived from r_cell; unchanged 3×3 at dx 20 µm). A radius-r_cell closing was measured first and rejected (175 spurious voids at dx 10 µm). Science test `test_mask_grid_independence.m` (fails on the old fixed 3×3). Residual: one-pixel quantization of the footprint rim and of the seal threshold.
- [~] 2.0b Rate-limited void sink (A′, researcher decision 2026-12-01): enclosed voids close by dt/τ_void of their area per step, τ_void = 1/k_lys ≈ 33 h `[Assumed — Phase Sweep Range]` ([Bull2020]: gradual necrotic volume loss). The first attempt (holes as free boundaries, 2e6a6b9) removed the dump but hollowed the tumour out and lost dormancy (runs 29–32, D7) and was reverted. Unit test: void flow linear in dt/τ_void. Pending: runs 34–38.
- [x] 2.0d **Late open-cavity hollowing (decided: keep, measure, revisit on trigger).** Measured from the recorded snapshots (envelope = footprint closed with a 0.2 mm disk and hole-filled; open cavity = envelope minus enclosed mask): every run, Phase 1 (P, R, U) and A′ (35–37), opens a cavity to the exterior at 672–720 h, just after the dormant window ends, and it grows to 0.5–2.6 mm² by 1200 h against 2.1–3.0 mm² of tissue. A′ does not change it (open cavity at 1200 h: 1.46 ± 0.88 vs 2.07 ± 0.49 mm², one-way ANOVA F(1,4) = 1.12, p = 0.35; n = 3 each, low power). Cause in the model: lysis on a pixel open to the exterior drives no flow (the run H–N cleft rule), so a cavity that opens through a cleft accumulates. **Decision (2026-12-01, researcher delegated to Claude's recommendation): keep the rule, measure, revisit on a trigger.** Reasons: (1) vascularisation may remove the starving core that drives the cleft, and the switch is expected during dormancy (< 600 h), before the cavity opens; (2) letting open-cavity lysis drive flow is the rule that crashed runs H–N and has no literature basis yet; (3) an empty exterior is a 2D, no-stroma modelling limit (in vivo a cleft would fill with host tissue), reported in the Discussion rather than patched. Actions: open-cavity area added to `compute_growth_metrics` (`src/metrics/compute_open_cavity_area.m`, `A_cavity_open`); **revisit trigger**: if a Phase 2 run's switch time exceeds the cavity opening time on any seed, or a cavity opens with vessels on, run a recorded diagnostic before any rule change.
- [ ] 2.0c Re-verify Gate 1 on the fixed model: recorded seeds 1–3 and dx 10 µm; update D1/D5.

## 2.1 VEGF verification
- [x] Science test `test_vegf_steady_profile.m`: line source vs v = s/(2√(D_v λ_v))·exp(−|x|/L); decay length 0.2280 vs 0.2279 mm, peak −0.2 %, exact FV conservation.

## 2.2 Vessel graph contract
- [x] SPEC §2.4 edge fields `age`, `stress_load` in `init_host_vessels` (nodes already carry `is_tip`); `src/vasculature/add_vessel_segment.m` appends a segment and new tip node. Unit test `test_add_vessel_segment.m`.

## 2.3 Poiseuille flow (`update_vessel_perfusion`, part 1)
- [ ] Pressures and flows on the graph, R_hyd = 8μL/(πr⁴), pressure boundary conditions on the parent inlet/outlet. Science test `tests/science/test_poiseuille_network.m`: Kirchhoff conservation at every junction; series/parallel networks against the analytical solution.

## 2.4 Stress-induced collapse
- [ ] r_eff = r0·max(0, 1 − σ/σ_collapse) [Jain2014, Stylianopoulos2012]. Gate 2 test: collapse when σ > σ_collapse.

## 2.5 Pruning
- [ ] Remove segments with Q = 0 or r_eff ≤ r_min for longer than T_prune. Unit tests (timer, removal, graph integrity).

## 2.6 Sprout initiation (`initiate_sprouts`)
- [x] Perfused, non-tip nodes with v > v_thresh and σ < σ_collapse sprout with probability dt·p_sprout·v/(v + K_v) ([Owen2009] Eq. 7); Delta–Notch exclusion d_notch = 0.2 mm; new tip one grid step up ∇v. Unit test `test_initiate_sprouts.m` (gating, spacing, direction, binomial rate, determinism).
- Finding (run 35 VEGF field): the parent vessels see v ≈ 7e-5 during dormancy (1/3000 of the tumour edge), so only p_sprout/K_v sets the sprouting rate (2 sprouts in 100 h at K_v = 1e-2, 22 at 1e-4). **Decision (researcher, 2026-12-01): p_sprout/K_v becomes a Phase 3 phase-diagram axis**; K_v = 1e-2 is a labelled default. Later options, not taken now: VEGF in physical units (so a literature K_v transfers), or sprouting from the host capillary bed.

## 2.7 Tip migration and branching (`migrate_tips`, `branch_tips`)
- [x] Migration: off-lattice continuum limit of [Owen2009] Eq. (8): dx = χ∇v·dt + √(2·D_tip·dt)·ξ, one new segment per step ("snail trail"); D_tip from [Owen2009], χ_tip `[Assumed — Phase Sweep Range]`. Unit test `test_migrate_tips.m` (drift, mean squared step 4·D·dt, domain edge, determinism).
- [x] Branching (`src/vasculature/branch_tips.m`, researcher decision 2026-12-01): [Anderson1998] Sect. 4.1 rules — only tips branch, only once the sprout is older than T_branch = ψ = 18 h, and not into occupied space (no node within r_anast). Rate k_branch·v/(K_v + v) per hour `[Assumed — Phase Sweep Range]`, because Anderson's P_b is per time step and the step is never stated; their endothelial-density condition has no counterpart here. The new tip starts one dx at right angles to the last segment. Unit test `test_branch_tips.m` (age gate, branch-point stop, space, VEGF, binomial rate, no RNG draws when idle).

## 2.8 Anastomosis (`resolve_anastomosis`)
- [x] A tip fuses with the nearest other node within r_anast = 20 µm ([Owen2009]: moving onto an occupied site, "possibly itself"); tip–tip fusion stops both. **Added rule (my interpretation, measured):** no fusion while the tip is within d_notch of its own base node — off-lattice, the first random steps otherwise re-fused 4/20 sprouts straight back onto their origin vessel (20 seeds: origin 4 → 0, reaching the opposite vessel 10 → 13). Nodes carry `base` for this. Unit test `test_resolve_anastomosis.m`; integration test `tests/science/test_anastomosis_perfusion.m`: a sprout reaches the vein in 6.5 h, carries no flow while blind (5e-19 mm³/s) and 1.2e-5 mm³/s once fused, Kirchhoff 6e-12.

## 2.9 Coupling (`src/engine/step_vasculature.m`)
- [x] Each step, before the fields: stress collapse (pixel mean cell stress), Poiseuille flow with the left parent as artery (both ends 25 mmHg) and the right as vein (both ends 15 mmHg) (researcher decision 2026-12-01), WSS, pruning, sprout initiation, tip migration, anastomosis, segment ageing. Perfused new vessels (|Q| > Q_perfused) supply O2 (`compute_vessel_source_map`). Snapshots store the vessel graph; histories record sprout and perfused-sprout segment counts.
- With p_sprout = 0 no random numbers are drawn: the staged code reproduces the live avascular trajectory bitwise (cells, O2, VEGF after 60 steps).
- Deferred: VEGF uptake by tip cells (SPEC lists it; needs a second vessel map in `step_vegf_pde`).

## 2.10 Gate 2 verification
- [x] Kirchhoff at every junction (`test_poiseuille_network`: 4.9e-14 of max flow); collapse above σ_collapse with flow diverting (`test_vessel_collapse`); bitwise seed determinism with angiogenesis on (`test_seed_determinism`: 162 sprout nodes after 20 h, identical; a different seed grows a different network).

### Pre-run checks (2026-12-01, unrecorded smoke runs in the staging copy)
- **Coupled smoke test** (p_sprout 0.02, K_v 1e-4, 600 h, old geometry): stable; 170–400 sprout segments, **none ever perfused**. Final state: chemotactic drift per step 1.7e-5 mm (median) vs random step 0.057 mm; VEGF at sprouts ~3e-5 vs 0.5 at the tumour; parents 1.64 mm (~7 VEGF decay lengths) from the dormant edge, no sprout node closer than 1.91 mm to the tumour centre. Of 21 sprout clusters, 7 touched only the artery, 6 only the vein, 8 neither, 0 joined both; each parent was isobaric, so no loop could carry flow. Also found: the Notch exclusion set contained every non-parent node, so no neo-vessel could ever sprout.
- **Decisions (researcher, 2026-12-01):** (A) parents moved to x = 2.0/4.0 mm; check run with p_sprout = 0 gives the same dormant size (D at 600 h 1.133 vs 1.129 mm); (B) pressure falls along each parent, inlet P_in at y = 0, outlet P_out at y = Ly; (C) tip branching after [Anderson1998] (2.7). Notch fix: exclusion around active tips and sprout bases, candidates perfused by flow (2.6).

## 2.11 First recorded angiogenesis runs
- [ ] Plan (researcher: "move on", 2026-12-01). Six recorded runs at dx 20 µm, 1200 h, current defaults (parents at x = 2.0/4.0 mm, pressure falling along each parent, branching on):
  - **Runs 40–42, avascular control** (p_sprout = 0, seeds 1–3): Gate 1 holds in the new geometry — dormant window within ±25 % of 260 h (runs 35–37) and D in window within 2 % of 1.117 mm on every seed. Needed because runs 35–37 used the old geometry.
  - **Runs 43–45, angiogenesis** (p_sprout = 0.02 /h [Owen2009], K_v = 1e-2, k_branch = 1/18 h⁻¹, seeds 1–3): a vascular switch. Perfused neo-vessels enter the tumour envelope during dormancy, and growth restarts earlier than in the matched-seed control. Refuted if the onset is not earlier than the control on at least 2 of 3 seeds, or if no perfused sprout node lies inside the tumour envelope by 600 h. Late size is read from cell count and A_closed, not the hole-filled D (D10).
  - **Definition (fixed 2026-12-01, before any 2.11 run finished):** "onset" in the run 43–45 hypothesis texts means the growth restart, i.e. the end of the dormant window (`compute_dormant_window`, `window.t_end_h`). It is not `summarize_run`'s `onset_h`, which marks the edge-shape instability; that is reported alongside. A run with no dormant window restarts at its first sample; one whose window reaches 1200 h never restarts.
  - **Changed after the runs (researcher decision 2026-12-02):** the window-end definition could not score runs 43 and 45: their plateau (D 1.04–1.11 mm at 240–288 h, as in the controls) ends before the window detector accepts a window, so it reports 0 h, and D flickers when a bay seals. Restart is instead the first time total cells exceed 1.5× the count at 288 h (`analysis/plot_angio_switch.m`, decision D12). The original measure's output is kept in the run 40–45 log entry.
  - Also checked: the 2.0d revisit trigger (switch time vs open-cavity time) and how often perfusion flickers (perfused count swinging 3–4× in a day in the smoke test).
  - Evidence decisions D11 (control) and D12 (switch).

## 2.11b Boom-bust diagnosis and radius adaptation (researcher decisions 2026-12-02)
- [x] Diagnosis (deterministic replays of runs 44 and 45, bitwise equal to their snapshots): WSS pruning ([Owen2009], τ < wss_crit for T_prune) removes flowing sprout bridges (no flowing sprout segment ever reaches wss_crit: max 0.34 Pa vs 0.833); connectivity collapses (514 → 11 segments in run 45); O2 supply stops (median cell O2 0.35 → 0.02); a necrosis wave follows and deterministic lysis removes the cohort ~80 h later. Refuted: stress closure, the 3× weaker pressure gradient, missing adaptation as the cause (with adaptation, sprouts still sit at τ median 0.015 Pa). Owen reports the same "periods of relative stagnation followed by sudden expansions".
- [x] Radius adaptation ([Owen2009] Eqs. 1–3, 22; Table 3), researcher decisions: all flowing segments adapt, parents included; non-flowing segments keep their radius; ε_t = 1e-2 (numerical, equilibrium shown independent of ε_t). `compute_wss_set_point`, `adapt_vessel_radii`, `relax_vessel_network`; unit tests for each; science test `test_radius_adaptation.m` (single-vessel root of S_tot to 0.8 %; network radii agree to 1.2e-4 for ε_t 1e-2 vs 1e-4).
- [x] Stimulus breakdown at the adapted equilibrium (run 45 network, 336 h): flowing sprouts carry only 0.6–5 % of Q_ref/H, so the metabolic term S_m is 2.2–3.7 and balance needs S_h down to −2.6, i.e. wall shear ~400× below the set point. Sprouts settle at median 25 µm (2–4× the 10 µm parents; 5–6 at R_max) with τ_w 0.04–1.4 dyn/cm², 6–200× below the pruning threshold 8.33 dyn/cm². Adaptation widens the bridges but lowers their shear (bridge flow is set by the rest of the network, τ ∝ Q/R³), so it cannot rescue them from pruning. The drive is Owen's Q_ref = 40 nL/min, ~200× the 0.198 nL/min that [Pries2001] Table 1 fitted to real networks (with conducted stimuli, which Owen omits). Cost: 259–499 iterations per step, 16–30 s per step (vs ~1 s).
- [x] **Decision (researcher, 2026-12-02): option 3.** Adaptation stays out of the time step: the engine is the code that produced runs 40–45, no reruns. The boom-bust of runs 43–45 is reported as model behaviour with the mechanism above; radius adaptation is reported as tested and not changing it. `relax_vessel_network` and its modules remain, with their tests, for a later phase (e.g. a Pries-fitted parameter set, which would need the conducted stimulus).

## 2.12 Phase close
- [ ] Full suite with coverage; EXPERIMENT_LOG entries approved; `dvc push`.
