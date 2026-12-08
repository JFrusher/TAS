# PARAMETER_TABLE.md — Phase 1 baseline parameters

Source of truth for values: `config/default_params.m`. Model units: **mm**, **h**. Oxygen is normalized by vessel O2 (`c_blood = 1`; with vessel pO2 ≈ 40 mmHg, c = 0.25 ≈ 10 mmHg). VEGF is normalized (dimensionless).

`[Assumed]` = no single literature source fixes this value; it is a modelling choice (and a phase-sweep axis later). `[Assumed — calibrated]` = tuned so that Gate 1 (1–2 mm avascular plateau) holds; see the Gate 1 runs in `docs/EXPERIMENT_LOG.md`.

## Domain & time

| Symbol | MATLAB field | Value | Unit | Meaning | Source |
|---|---|---|---|---|---|
| L_x, L_y | `params.domain.Lx`, `.Ly` | 8.0 | mm | domain size | SPEC.md §2.1 had 6 mm; 8 mm from 2026-12-02 (researcher decision; run 43 reached the 6 mm edge at 1061 h) |
| Δx, Δy | `params.domain.dx`, `.dy` | 0.02 | mm | grid spacing (≈ one cell diameter) | SPEC.md §2.1 |
| N_x, N_y | `params.domain.Nx`, `.Ny` | 300 | – | grid cells (derived L/Δx) | derived |
| T_end | `params.time.t_end` | 1200 | h | horizon (~50 d) | SPEC.md §5.2 |
| Δt_bio | `params.time.dt_bio` | 0.5 | h | ABM step | SPEC.md §2.1 |
| Δt_pde | `params.time.dt_pde` | 0.5 | h | VEGF backward-Euler step (implicit → no CFL bound) | [LeVeque2007] |
| – | `params.time.save_interval` | 12 | h | history sampling | – |
| – | `params.time.snapshot_interval` | 48 | h | spatial snapshot interval in recorded runs | – |

## Continuum (oxygen, VEGF)

| Symbol | MATLAB field | Value | Unit | Meaning | Source |
|---|---|---|---|---|---|
| D_c | `params.pde.D_c` | 7.2 (= 2.0e-9 m²/s) | mm²/h | O2 diffusivity in tumor tissue | [Grote1977] |
| c_blood | `params.pde.c_blood` | 1 | – | vessel O2 (normalization) | definition |
| P_c | `params.pde.P_c` | 1.0e4 | 1/h | O2 transfer coeff. (permeability × S/V) of a vessel of radius r0_vessel; a vessel of radius r_eff transfers P_c·r_eff/r0_vessel ([Owen2009] Eq. 5, 2πR) | [Assumed] |
| P_host | `params.pde.P_host` | 500 | 1/h | host capillary-bed O2 supply; zero in grid cells holding a tumor cell | [Assumed] |
| k_reg | `params.pde.k_reg` | 1/168 | 1/h | host-bed regression rate under the tumour footprint (co-option ~7 d); Inf = immediate (rule before 2026-12-02), 0 = none | [Holash1999] mechanism, [Assumed — Phase Sweep Range] value (RESEARCH_PLAN 6.3) |
| λ_c,host | `params.pde.lambda_c_host` | 100 | 1/h | host tissue O2 consumption (host c → P/(P+λ) ≈ 0.83) | [Assumed] |
| k_uptake,c | `params.pde.k_uptake_c` | 800 | 1/h | viable tumor O2 uptake at full packing; gives L = √(D_c/k) ≈ 95 µm | [Assumed] |
| D_v | `params.pde.D_v` | 0.036 (= 1.0e-11 m²/s) | mm²/h | VEGF diffusivity (value from SPEC.md; reported values span ~1e-11–1e-10 m²/s — verify against source before Phase 2 sweeps) | [MacGabhann2004] |
| k_sec,v | `params.pde.k_sec_v` | 1.0 | 1/h | max hypoxic VEGF secretion | [Assumed] |
| k_uptake,v | `params.pde.k_uptake_v` | 1.0 | 1/h | endothelial VEGF uptake (perfused vessel cells) | [Anderson1998] form, [Assumed] value |
| γ | `params.pde.gamma_tension` | 3e-5 | mm³/h | surface tension × tissue mobility in the Laplace–Young boundary condition P = γκ (0 = free boundary). Stabilising scale: mode l relaxes at γ·l(l²−1)/R³. Default 3e-5 = smallest γ tested that passes Gate 1 (runs P–R). It sets the dormancy length (≈ 290 / 504 / 912 h at 3e-5 / 1e-4 / 3e-4, runs P, S, T). **Phase 2 sweep axis, range [3e-5, 3.7e-4]**: the upper end is the guarded explicit-step bound σ_κ³e^{3/2}/(3^{3/2}Δt). The measured aggregate η/σ maps to γ ≈ 1.8e-4 (neural retina) to 6e-3 (hydra) at R = 0.55 mm (docs/LITERATURE_NOTES.md) | [Greenspan1976] form; range [Mombach2005]; value [Assumed — Phase Sweep Range] |
| σ_κ | `params.pde.curv_smooth` | 0.06 | mm | Gaussian smoothing length for the boundary curvature estimate. At dx = 20 µm, R = 0.4 mm: σ = 1 dx gives ±236 % curvature noise, 2 dx ±46 %, **3 dx ±9 %** (l = 5 amplitude kept 68 %), 4 dx ±3 % (54 %) | [Assumed], chosen from that measurement |
| λ_v | `params.pde.lambda_v` | ln 2 ≈ 0.693 | 1/h | VEGF decay (1 h half-life) | [Assumed] |

`K_m_c` (SPEC.md §3.1) is **omitted**: Phase 1 uses linear uptake so the O2 problem stays linear and an M-matrix (bounded 0 ≤ c ≤ 1 without clipping).

## Tumor cells (ABM)

| Symbol | MATLAB field | Value | Unit | Meaning | Source |
|---|---|---|---|---|---|
| R_0 | `params.abm.R0` | 0.15 | mm | initial spheroid radius | SPEC.md §2.3 |
| N_0 | (derived) | 199 | – | hex packing inside R_0 (SPEC: ~150–200) | derived |
| r_cell | `params.abm.r_cell` | 0.01 | mm | cell radius (20 µm diameter) | [Assumed] |
| τ_void | `params.abm.tau_void` | 1/k_lys ≈ 33 | h | enclosed-void closing time: each step removes dt/τ_void of the void area | [Assumed — Phase Sweep Range]; gradual necrotic volume loss per [Bull2020]; default ties it to the necrotic dissolution rate k_lys (Phase 2 step 2.0b, D6/D7) |
| P_in | `params.vasc.P_in` | 3333 | Pa | inlet pressure: y = 0 end of each parent vessel (25 mmHg) | [Owen2009] Table 3; arrangement: researcher decision 2026-12-01 (revised: pressure falls along each parent) |
| P_out | `params.vasc.P_out` | 2000 | Pa | outlet pressure: y = Ly end of each parent vessel (15 mmHg) | [Owen2009] Table 3 |
| Q_perfused | `params.vasc.Q_perfused` | 1e-12 | mm³/s | numerical floor for 'carries flow' (O2 source, perfused count): blind sprouts ~1e-19 (round-off), capillary loop ~1e-5 | numerical tolerance, not a physical parameter |
| o2_map | `params.vasc.o2_map` | 'perfused' | — | rule for the vessel nodes that supply O2: 'perfused' = flowing or parent nodes, weight r_eff/r0_vessel; 'perfused_unweighted' = same nodes, every open segment at weight 1 (ablation A5) | [Owen2009] Eq. 5 (default); ablation switch |
| vegf_map | `params.vasc.vegf_map` | 'all' | — | rule for the vessel nodes that take up VEGF: 'all' = every endothelial node, weight r_eff/r0_vessel; 'perfused_unweighted' = flowing or parent nodes, weight 1 (ablation A6) | [Anderson1998] (default); ablation switch |
| H_in | `params.vasc.H_in` | 0.45 | – | inflow discharge haematocrit (uniform under symmetric splitting) | [Owen2009] Table 3 |
| µ_plasma | `params.vasc.mu_plasma` | 1.2e-3 | Pa·s | plasma viscosity; blood viscosity = µ_plasma·µ_rel(R, H) ([Owen2009] Eqs. 19–21 = [Pries1994] Eqs. 5, 9, 10) | [Assumed — Owen2009 Table 3 lists 1.2 with garbled units; read as 1.2 cP; neither [Pries1994] nor [Pries2001] states a value] |
| r_min | `params.vasc.r_min` | 1e-3 | mm | smallest radius that carries flow; collapsed radii below it snap to 0 | [Owen2009] Table 3 R_MIN |
| σ_collapse | `params.vasc.sigma_collapse` | 3.3e3 | Pa | stress that would bring the radius to zero: r_eff = r0·max(0, 1 − σ/σ_collapse) (SPEC 2.4); with the r_min snap, flow actually stops at σ_collapse·(1 − r_min/r0) (0.875 σ_collapse for 8 µm, 0.75 for 4 µm) | [Assumed — Phase Sweep Range 2–8 kPa]: no literature threshold; luminal pressure 25 mmHg [Owen2009], tumour stresses 0.37–8 kPa [Stylianopoulos2012] |
| τ_crit | `params.vasc.wss_crit` | 0.833 | Pa | wall shear stress below which the pruning timer runs (8.33 dyn/cm²) | [Owen2009] Table 3 (Owen's τ_w = RΔP/L vs Poiseuille rΔP/(2L): factor-2 notation to confirm) |
| T_prune | `params.vasc.T_prune` | 66.7 | h | time a segment survives under-perfused or collapsed (4000 min) | [Owen2009] Table 3 |
| k_s | `params.vasc.k_s` | 1.15 | – | shrinking tendency in the adaptation stimulus S = S_h + S_m − k_s ([Owen2009] Eqs. 1–3, reduced [Pries2001] law, conducted stimuli neglected) | [Owen2009] Table 3 |
| k_p | `params.vasc.k_p` | 1.0 | – | weight of the pressure-dependent WSS set point τ_e(P) in S_h | [Owen2009] Table 3; τ_e(P) = [Owen2009] Eq. 22 = [Pries2001], P in mmHg, τ in dyn/cm², log10 |
| k_m | `params.vasc.k_m` | 5/3 | – | metabolic stimulus weight, S_m = k_m·log10(Q_ref/(Q·H) + 1) | [Owen2009] Table 3 |
| τ_ref | `params.vasc.tau_ref` | 0 | dyn/cm² | offset in S_h = log10(τ_w + τ_ref) | [Owen2009] Table 3 |
| Q_ref | `params.vasc.Q_ref` | 6.667e-4 | mm³/s | metabolic reference flow (4e-5 cm³/min) | [Owen2009] Table 3 |
| ε_t | `params.vasc.eps_adapt` | 1e-2 | – | adaptation pseudo-time step R ← R(1 + ε_t·S) | [Owen2009] Table 3 uses 1e-4. 1e-2 is a numerical choice: converged radii do not depend on ε_t at a fixed stimulus tolerance (`tests/science/test_radius_adaptation.m`: network radii agree to 1.2e-4 for ε_t = 1e-2 vs 1e-4); 1e-4 needs thousands of iterations per step |
| R_reltol | `params.vasc.R_reltol` | 1e-4 | – | stop when max \|ΔR/R\| < R_reltol, i.e. \|S\| < R_reltol/ε_t = 0.01 (stricter than Owen's \|S\| < 1); radius error 0.8 % on a single vessel | [Owen2009] Table 3 |
| R_max | `params.vasc.r_max` | 0.05 | mm | largest adapted radius | [Owen2009] Table 3 R_MAX |
| – | `params.vasc.adapt_max_iter` | 2e5 | – | iteration cap; hitting it raises `relax_vessel_network:converge` | [Assumed — numerical guard] |
| K_v | `params.vasc.K_v` | 1e-2 | – | VEGF half-saturation of the sprouting rate dt·p_sprout·v/(v + K_v) ([Owen2009] Eq. 7) | [Assumed — Phase Sweep Range]; Owen's V_sprout = 0.001 is in other VEGF units. Parent vessels see v ≈ 7e-5 during dormancy (run 35), so v ≪ K_v and the rate is dt·p_sprout·v/K_v: only p_sprout/K_v matters. **Decision 2026-12-01: p_sprout/K_v is a Phase 3 phase-diagram axis**; 1e-2 is a labelled default, not a calibration |
| v_thresh | `params.vasc.v_thresh` | 0 | – | VEGF below which no sprout starts (SPEC 2.4) | [Assumed — 0: the saturating rate needs no threshold] |
| d_notch | `params.vasc.d_notch` | 0.2 | mm | Delta–Notch exclusion radius around a sprout | [Owen2009] R_ex = 5 lattice sites × 40 µm |
| T_branch | `params.vasc.T_branch` | 18 | h | branching age: a tip branches only when its sprout is older than this | [Anderson1998] Sect. 4.2, ψ = 0.5 × τ (1.5 days) = 0.75 days |
| k_branch | `params.vasc.k_branch` | 1/18 | 1/h | branching rate of a mature tip at saturating VEGF, × v/(K_v + v) | [Assumed — Phase Sweep Range 0.01–0.2]: [Anderson1998] P_b is per time step and the step is never stated |
| r_sprout | `params.vasc.r_sprout` | 4e-3 | mm | radius of a new sprout | [Assumed — capillary scale] |
| D_tip | `params.vasc.D_tip` | 3.2e-3 | mm²/h | tip random motility (53.3 µm²/min) | [Owen2009] Table 4 |
| χ_tip | `params.vasc.chi_tip` | 0.256 | mm²/h per unit v | chemotactic coefficient: tip drift χ∇v | [Assumed — Phase Sweep Range]: scale D_tip·γ from [Owen2009] Table 4 (γ = 8e4 µm per Owen VEGF unit; units do not transfer) |
| r_anast | `params.vasc.r_anast` | 0.02 | mm | anastomosis capture radius ("same lattice site" off-lattice) | [Owen2009] half of the 40 µm lattice spacing |
| envelope radius | `params.metrics.envelope_radius` | 0.2 | mm | closing radius defining the tumour envelope; open-cavity area = envelope minus enclosed mask (observable only) | [Assumed — measurement scale] (decision 2.0d) |
| lesion scale L0 | `params.metrics.L0` | 1.0 | mm | length scale of Da_O2 (SPEC 5.1) | [Folkman1971] 1–2 mm limit |
| reference time | `params.regime.t_ref_h` | 408 | h | time of the reference cell count N_ref for restart/breakout | Researcher decision 2026-12-03: mean core onset (first sample with N_anoxic > 50) of the 8 mm avascular baseline, runs 47–51 (`docs/EXPERIMENT_LOG.md`); was 288 h (D12, 6 mm) |
| restart factor | `params.regime.restart_factor` | 1.5 | – | restart = first time cells exceed this × N_ref | researcher decision D12 |
| breakout factor | `params.regime.breakout_factor` | 2.0 | – | breakout = cells above this × N_ref at the end | RESEARCH_PLAN 4.4 |
| crash fraction | `params.regime.crash_frac` | 0.1 | – | crash = consecutive samples each losing more than this fraction of cells | decision D13 |
| crashes to abort | `params.regime.min_crashes` | 2 | – | aborted switch if at least this many crashes | RESEARCH_PLAN 4.4 |
| mask closing half-width | derived: 2·`r_cell` (`compute_tumor_masks`) | 0.02 | mm | bridges gaps between cell centres up to ~two cell diameters; 3×3 pixels at dx 20 µm, 5×5 at 10 µm | [Assumed — derived from r_cell] (Phase 2 step 2.0a; evidence in `tests/science/test_mask_grid_independence.m`) |
| T_cycle | `params.abm.T_cycle` | 24 | h | cell-cycle duration | [Assumed] |
| c_hyp | `params.abm.c_hyp` | 0.25 | – | hypoxic threshold (~10 mmHg) | [HockelVaupel2001] |
| c_nec | `params.abm.c_nec` | 0.05 | – | necrotic threshold (~2 mmHg) | [Assumed] |
| T_nec | `params.abm.T_nec` | 6 | h | sustained anoxia before necrosis | [Assumed] |
| k_lys | `params.abm.k_lys` | 0.03 | 1/h | necrotic area dissolution rate | [Greenspan1972] mechanism, [Assumed — calibrated] value |
| k_apo | `params.abm.k_apo` | 0.1·ln2/T_cycle = 2.9e-3 | 1/h | apoptosis rate of viable cells; 0 = off (ablation) | [Holmgren1995] mechanism, [Assumed — Phase Sweep Range] value (RESEARCH_PLAN 6.1) |
| K_cyc | `params.abm.K_cyc` | 0.25 (= c_hyp) | – | O2 half-saturation of cycle speed c/(c+K_cyc), scaled to 1 at c_blood; 0 = fixed T_cycle (ablation) | [Assumed — Phase Sweep Range] (RESEARCH_PLAN 6.2; Alarcón et al. 2003 checked, gives no rate law) |
| – | `params.abm.r_min_frac` | 0.3 | – | necrotic cell removed below this radius fraction | [Assumed] |
| k_repulsion | `params.abm.k_repulsion` | 0.25 | – | fraction of pair gap error relaxed per mechanics iteration (μ k Δt_mech) | [Drasdo2005] form, [Assumed] value |
| β_adh | `params.abm.beta_adh` | 0.2 | – | adhesion / repulsion stiffness ratio. Was 0.5 for runs I–O; restored 2026-11-30: 0.5 packs cells to 0.65× contact and shrinks the plateau below the band | [Drasdo2005] form, [Assumed] value |
| ε_adh | `params.abm.eps_adh` | 0.1 | – | adhesion range as fraction of contact distance (0.5 for runs I–O; restored 2026-11-30) | [Assumed] |
| – | `params.abm.n_mech_iter` | 10 | – | mechanics iterations per Δt_bio | [Assumed] |
| E_cell | `params.abm.E_cell` | 1.0e3 | Pa | cell elastic modulus for stress readout | [Assumed] |
| σ_arrest | `params.abm.sigma_arrest` | 6.0e3 | Pa | proliferation-arrest stress (45 mmHg ≈ 6 kPa lower end) | [Helmlinger1997] |

## Vasculature (Phase 1: parent vessels only)

| Symbol | MATLAB field | Value | Unit | Meaning | Source |
|---|---|---|---|---|---|
| x_parent | `params.vasc.x_parent` | [3.0, 5.0] | mm | parent vessel x-positions (1 mm either side of the centre) | [2.0, 4.0] in the 6 mm domain; SPEC.md §2.3; moved from [0.8, 5.2] 2026-12-01 (researcher decision): ~2 VEGF decay lengths from the dormant edge. Dormant size unchanged (600 h, p_sprout = 0: D 1.133 vs 1.129 mm) |
| r_0 | `params.vasc.r0_vessel` | 0.01 | mm | parent vessel radius | [Assumed] |
| p_sprout | `params.vasc.p_sprout` | 0 (Phase 2 runs: 0.02) | 1/h | maximum sprouting rate per perfused vessel node; 0 = angiogenesis off (Gate 1) | [Owen2009] Table 4 (0.333e-3 /min) |
| l_node_ref | `params.vasc.l_node_ref` | 0.02 | mm | parent-vessel length that p_sprout refers to: a parent node, one per dy, sprouts at dt·p_sprout·(dy/l_node_ref)·v/(K_v + v); sprout nodes keep weight 1 | Numerical choice (researcher decision 2026-12-08): equal to the default dy, so default runs are unchanged bit for bit, and refining dx keeps the sprouting rate per mm of parent. [Owen2009] Eq. 7 is per lattice site (40 µm there) |

Phase 2 parameters (`v_thresh`, `K_v`, `d_notch`, `s_tip`, `sigma_vegf_bias`, `r_anast`, `sigma_collapse`, `T_prune`) are added with the vascular modules that use them.

## Gate 1 criteria (SPEC §6, redefined 2026-11-30 by the researcher)

| Symbol | MATLAB field | Value | Unit | Meaning | Source |
|---|---|---|---|---|---|
| – | `params.gate.D_band_mm` | [1 2] | mm | dormant diameter band | [Folkman1971], SPEC |
| – | `params.gate.dRdt_max_um_per_h` | 0.2 | µm/h | dormancy growth-rate limit | SPEC §5.2 |
| – | `params.gate.min_dormant_h` | 200 | h | minimum dormant window | researcher decision |
| – | `params.gate.slope_halfwidth_h` | 24 | h | half-width of the local dR/dt fit | [Assumed] |

## Reproducibility

| Symbol | MATLAB field | Value | Unit | Meaning | Source |
|---|---|---|---|---|---|
| seed | `params.seed` | uint32(1) | – | `rng(seed, 'twister')` | CLAUDE.md §4 |

## Citation keys
All keys resolve in `CITATION.bib`: Folkman1971, Anderson1998, Owen2009, Drasdo2005, Stylianopoulos2012, Grote1977, MacGabhann2004, Jain2014, Greenspan1972, Greenspan1976 (Darcy tissue flow, `src/pde/solve_tissue_pressure.m`), Helmlinger1997, HockelVaupel2001, Mombach2005 (γ sweep range), Holash1999 (host-bed regression, `src/vasculature/update_host_bed.m`), Krogh1919, LeVeque2007, Bull2020 (void closing time), Pries1994 (in vivo blood viscosity law), Pries2001 (read; radius adaptation, not used).
