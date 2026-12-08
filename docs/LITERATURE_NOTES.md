# LITERATURE_NOTES.md — verification record for mechanisms before they enter the code

Rule (CLAUDE.md §6): a key goes into `CITATION.bib` and a code header only after the claim it supports has been **read**, not recalled. Each item below says what was verified, against which text, and what is still unverified.

---

## 2026-11-30 — Surface tension (Laplace–Young) boundary condition for Darcy tissue flow

**Why:** runs G, H and J show edge fingering that our Darcy model (lap P = q, P = 0 on the boundary, u = −grad P) cannot suppress (see `docs/EXPERIMENT_LOG.md`). Candidate regularisation: surface tension from cell–cell adhesion.

### DOIs checked on Crossref (metadata only)

| Proposed key | Reference | DOI | Content verified? |
|---|---|---|---|
| Greenspan1976 | Greenspan (1976) J Theor Biol 56(1):229–242, "On the growth and stability of cell cultures and solid tumors" | 10.1016/S0022-5193(76)80054-9 | abstract-level (below) |
| ByrneChaplain1996 | Byrne & Chaplain (1996) Math Comput Model 24(12):1–17, "Modelling the role of cell-cell adhesion in the growth and development of carcinomas" | 10.1016/S0895-7177(96)00174-4 | secondary only (below) |
| ByrneChaplain1997 | Byrne & Chaplain (1997) Eur J Appl Math 8(6):639–658, "Free boundary value problems associated with the growth and development of multicellular spheroids" | 10.1017/S0956792597003264 | no |
| FriedmanReitich1999 | Friedman & Reitich (1999) J Math Biol 38(3):262–284, "Analysis of a mathematical model for the growth of tumors" | 10.1007/s002850050149 | no |
| Cristini2003 | Cristini, Lowengrub & Nie (2003) J Math Biol 46(3):191–224, "Nonlinear simulation of tumor growth" | 10.1007/s00285-002-0174-6 | no (paywalled) |
| MacklinLowengrub2007 | Macklin & Lowengrub (2007) J Theor Biol 245(4):677–704, "Nonlinear simulation of the effect of microenvironment on tumor growth" | 10.1016/j.jtbi.2006.12.004 | no |

### What was actually read

1. **Boundary condition, read verbatim.** arXiv:1912.04944, "Nonlinear simulation of an elastic tumor-host interface". Full text extracted with `pdftotext`; quote from §1:
   > "the original model using Darcy's law (flow through a porous media) [Greenspan1976, Roose et al.2007] … is closed by introducing the Laplace-Young condition for internal pressure (p)∂Ω = γκ (derived from the surface energy of the tumor-host interface) … velocity of the moving interface V = −µ(∇p)∂Ω · n, where γ is the surface tension coefficient and κ is the mean curvature."

   That is exactly our model with P = 0 replaced by P = γκ. Bibliographic details of this arXiv paper (authors, venue) are still to be confirmed before it is cited.
2. **Greenspan 1976, abstract-level** (indexing services, web search). It models pressure inside growing cultures, treats cell adhesion as the source of surface tension, and finds that surface tension keeps the colony compact while growth or necrotic-core changes can destabilise it. The paper's equations have not been read.
3. **Byrne & Chaplain 1996, secondary sources.** Cell–cell adhesion enters as a boundary surface tension through a Gibbs–Thomson relation. A later analysis quotes the boundary condition as p = κ in non-dimensional form. The primary text has not been read. One review gives the year inconsistently (1996 vs 1998), and another cites a related 1995 Math Biosci paper; check before citing.
4. **Pham, Frieboes, Cristini & Lowengrub, J R Soc Interface 8:16–29** (PMC3024820; DOI 10.1098/rsif.2010.0194 still to be confirmed on Crossref). Readable text, but the equations are images. Confirmed from the text:
   - Darcy law with "α⁻¹ the cell motility" (Eq. 2.7).
   - Laplace–Young condition (Eq. 2.8), "τ is the surface tension used to model cell–cell adhesion and κ is the local total curvature".
   - A 3D linear stability analysis with spherical harmonics and modified Bessel functions (Eq. 2.23), in which instability increases with apoptosis and decreases with adhesion.

   The exact dispersion relation was not readable.

### Not verified, so not to be cited for specific equations

- The dispersion relations of Cristini 2003 and Pham et al. They are 3D or growth-driven forms, and our model is 2D with sinks only.

### Our own derivation (needs researcher review)

Our tissue-flow problem in 2D: disk of radius R, uniform sink q > 0 inside, lap P = q, P = γκ on the boundary r = R + δ cos(lθ), and boundary velocity V = −∂P/∂n.

- Base state: P₀ = q(r² − R²)/4 + γ/R, so dR/dt = −qR/2 (the boundary retreats to fill the sink).
- Curvature: κ = 1/R + δ(l² − 1)cos(lθ)/R² + O(δ²).
- Perturbation: P₁ = A r^l cos(lθ), with A from the boundary condition at first order: A R^l = δ[γ(l² − 1)/R² − qR/2].
- Normal velocity at first order gives

> **dδ/dt = (l − 1) · δ · [ q/2 − γ·l(l + 1)/R³ ]** (2D, sink-driven Darcy flow with surface tension)

- **γ = 0:** every mode l ≥ 2 grows at rate (l − 1)q/2, faster for shorter wavelengths. The problem is ill-posed, and the fastest-growing finger is set by the grid. This matches runs G, H and J.
- **γ > 0:** mode l is stable when l(l + 1) > qR³/(2γ). There is a finite band of unstable modes, so the finger wavelength becomes physical and mesh-independent.
- **l = 1** is a translation (rate 0), as it should be.

Status: derived here, not taken from a paper. Before step 4 (science test), the derivation needs your check, and ideally a cross-check against the Cristini 2003 / Pham et al. limits once their full text is available.

**Correction, 2026-11-30 (runs K/L):** this relation does **not** describe our model's instability. It predicts that every mode grows, the shortest fastest (grid scale). The grid-refinement test instead found a selected mode, l = 5 at R ≈ 0.39 mm on both dx = 20 and 10 µm, with high modes staying small (`docs/EXPERIMENT_LOG.md`, runs K/L). The missing ingredient is O2-limited proliferation at the rim: in this model the boundary moves outward by rim growth, which depends on local O2, and inward by core lysis. A uniform interior sink represents only the second. A correct relation needs the nutrient field perturbation, as in the diffusional-instability analyses of the Cristini/Lowengrub line, whose equations are still unread here. The derivation above stays as a record of the reasoning, but must not be used for a science test.

Sources: [Crossref](https://api.crossref.org) · [arXiv:1912.04944](https://arxiv.org/pdf/1912.04944) · [PMC3024820](https://pmc.ncbi.nlm.nih.gov/articles/PMC3024820) · [Springer, Cristini 2003](https://link.springer.com/article/10.1007/s00285-002-0174-6) · [St Andrews portal, Byrne & Chaplain 1996](https://research-portal.st-andrews.ac.uk/en/publications/modelling-the-role-of-cell-cell-adhesion-in-the-growth-and-develo/) · [Greenspan 1976 record](https://www.scilit.net/publications/135d4616f157db678aaa96167cbd7878)

### Surface-tension relaxation (the γ-term on its own), used for `tests/science/test_surface_tension_relaxation.m`

One-phase interior problem: lap P = 0 inside r = R + δ cos(lθ), P = γκ on the boundary, V = −∂P/∂n. To first order:

- P = γ/R + γ κ_l (r/R)^l cos(lθ), with κ_l = δ(l² − 1)/R².
- Hence **dδ/dt = −γ l (l² − 1) δ / R³**.

This is the standard one-phase Hele-Shaw surface-tension decay, and the γ-part of the derivation above. It does not involve the uniform-sink term that was wrong. The science test checks the solver against P₁ = γκ_l(r/R)^l using the curvature the estimator actually delivers. It agrees to within 2–6 % for l = 3, 4, 6. Against the ideal rate the ratios are 0.93, 0.80, 0.71, which is the damping from curvature smoothing (σ = 3 dx).

**Lattice side-effect.** A pixelated disk has a small mode-4 curvature (≈ 1 % of 1/R at R = 30 cells), which drives a transient mode-4 flow. It stops once the shape bends by δ₄ ≈ κ₄R²/15, about 0.2 µm here, far below a cell size. The sweep runs track A4 and A8 to confirm no grid-aligned growth.

### Explicit-step stability bound for surface tension (guard in `src/abm/apply_tissue_flow.m`)

Each step moves cells once by u = −grad P, so mode l of the boundary changes by a factor 1 − r_l, with r_l = γ·Δt·l(l² − 1)·a_l / R³. Here a_l is the curvature-smoothing damping.

- **Guard:** r_l ≤ 1 for every l, i.e. no mode relaxes past zero in one step. This is stricter than the classic |1 − r_l| ≤ 1.
- **Damping model:** with Gaussian smoothing, a_l ≈ exp(−(lσ/R)²/2). Measured damping is at or below this model for l = 3–14 at R = 0.2 and 0.4 mm (e.g. l = 8, R = 0.4: 0.31 measured vs 0.49 model), so the bound is conservative.
- **Worst mode:** l·(l²−1)·a_l ≈ l³ e^{−(lσ/R)²/2} peaks at l* = √3 R/σ.
- **Result:** γ ≤ γ_max = σ³ e^{3/2} / (3^{3/2} Δt), **independent of R**. For σ = 0.06 mm and Δt = 0.5 h, γ_max ≈ 3.7e-4 mm³/h. The guard throws `apply_tissue_flow:tensionUnstable` above it. A unit-test setup with σ = 0.03 mm and γ = 1e-4 was refused, correctly, since its bound is 4.7e-5.


## 2026-11-30 — Literature range for γ (`params.pde.gamma_tension`), a Phase 2 sweep axis

**Decision (researcher, 2026-11-30):** γ becomes a phase-sweep axis in Phase 2, with its range set from measured tissue properties. Default stays 3e-5 mm³/h, the smallest γ tested that passes Gate 1 (runs P–R). Runs P–V show γ sets the dormancy length (≈ 290 / 504 / 912 h at 3e-5 / 1e-4 / 3e-4); γ = 0 has no plateau (run V).

### What was read

**[Mombach2005]**, arXiv:cond-mat/0411647v2 full text (HTML rendering). Journal details confirmed on Crossref: Physica A 352(2–4):525–534, DOI 10.1016/j.physa.2005.02.008.
- 2D rounding, Eq. (1): "T_c = (η/σ) R", R = final radius. T_c is the exponential relaxation time of the deformation d = M/m − 1 of the fitted ellipse.
- 3D, Eq. (2): T_c = β(η/σ)R, with β ≈ 0.95.
- Hydra aggregates (2D): "η/σ = 0.5 ± 0.2 min/μm". σ was not measured; η = 3e4 Pa·s assumes σ = 1 mN/m.
- Chick embryonic neural retina (3D): "η/σ is 16.8 ± 4.5 min/μm". σ was measured by compression plate, "1.6 ± 0.6 mN/m" (days 6–7) and "4.0 ± 1.0 mN/m" (days 8–9), giving "η ≃ (4 ± 2)×10^6 Pa.s".

Search-level only, not cited: compression-plate tissue surface tensions span ≈ 0.33–20 dyn/cm (= mN/m), and an aggregate of a cancer-related cell line reads ≈ 22.8 dyn/cm (JoVE protocol 2739).

### Mapping to our γ (own derivation, needs researcher review)

- In our model, the l = 2 (ellipse) mode relaxes at λ₂ = γ·l(l² − 1)/R³ = 6γ/R³ (one-phase Hele-Shaw, see above).
- Matching it to the measured rate 1/T_c = (σ/η)/R at the radius of interest gives **γ = (σ/η)·R²/6**.
- At the dormant radius R ≈ 0.55 mm (D ≈ 1.10 mm):

| source | σ/η | γ at R = 0.55 mm |
|---|---|---|
| neural retina (σ measured) | 1/16.8 µm/min = 3.6e-3 mm/h | **1.8e-4 mm³/h** |
| hydra (σ not measured) | 2 µm/min = 0.12 mm/h | **6.1e-3 mm³/h** |

### Caveats

1. The scaling differs. Our Darcy flow relaxes ∝ 1/R³; a viscous liquid drop relaxes ∝ 1/R. So the match holds only at the chosen R, and a factor of 2 in R changes γ by 4.
2. The measurements are free aggregates in medium. A tumor embedded in host tissue also has to displace the host, which slows rounding. So these values are upper bounds for an embedded tumor.
3. Neural retina and hydra are not tumor tissue. No tumor-specific η/σ has been read yet.

### Consequence for the sweep

- **Sweep range:** γ ∈ [3e-5, 3.7e-4] mm³/h, i.e. from the Gate 1 minimum up to the explicit-step bound. This includes the neural-retina value, 1.8e-4.
- The hydra-derived value, 6e-3, is 16× above the explicit bound. Reaching it would need an implicit (or sub-stepped) surface-tension update. That is a numerical change, to be decided before Phase 2 if the sweep should go that high.

## 2026-12-01 — Phase 2 vascular parameters (steps 2.3–2.8): sources read, proposed values

Proposals only: nothing here is in `config/` yet. Each value needs researcher approval before its step is coded.

### DOIs checked on Crossref (metadata only)
- [Owen2009] 10.1007/s00285-008-0213-z — J Math Biol 58(4–5):689–721 (Crossref issue date 2008; volume year 2009).
- [Stylianopoulos2012] 10.1073/pnas.1213353109 — PNAS 109(38):15101–15108.
- [Pries2001] 10.1152/ajpheart.2001.281.3.H1015 — Am J Physiol Heart Circ Physiol 281(3):H1015–H1025.
- [Padera2004] 10.1038/427695a — Nature 427(6976):695.

### What was actually read
**[Owen2009]**, full text (Oxford Research Archive PDF, text extracted locally). Quotes are from the PDF text, with table/equation numbers.
- Flow, App. A.3, Eq. (18): "laminar steady Poiseuille flow", Q = πR⁴ΔP / (8 µ(R, H) L), with µ = µ0·µrel(R, H) "a haematocrit and radius dependent blood viscosity [40]" (= [Pries2001]); µrel given by Eqs. (19)–(21). Nodal pressures from mass conservation at every non-boundary node with "specified inflow and outflow pressures (Pin and Pout)".
- Table 3: "Pin 25 (mmHg)", "Pout 15 (mmHg)", "Hin 0.45", "µ0 1.2 (g cm min−2)" (units as printed; they are not viscosity units — the plasma value 1.2 is presumably cP; to be checked against [Pries2001] before use), "RMIN 1 (µm)", "RMAX 50 (µm)".
- Pruning, Sect. 2.1: "if the wall shear stress in a vessel falls below a threshold value, τw^crit, then a timer starts … If the timer remains active for longer than a prescribed period, Tprune … then that branch is removed". The threshold was chosen "an order of magnitude less than the typical WSS seen in our basic simulations". Table 3: "τw^crit 8.3̇ (dynes cm−2)", "Tprune 4,000 (min)". τw = RΔP/L.
- Sprouting, Sect. 2.2, Eq. (7): P_sprout = Δt · P_sprout^max · V / (V_sprout + V), zero if the cell count at the site exceeds E_m, and zero within "a radius of exclusion, Rex" of another sprout ("lateral inhibition via Delta–Notch signalling"). Table 4 (endothelial): "Psprout^max 0.3̇ × 10−3 (min−1)", "Vsprout 0.001", "Em^max 2"; Table 1: "Rex 5" (lattice sites, Δx = 40 µm).
- Tip migration, Eq. (8): a lattice random walk biased up VEGF, P_ij ∝ (Δt D / d_ij² Δx²)·(1 + γ (V_j − V_i)/(d_ij Δx)) with crowding weights. Table 4 (endothelial): "D 53.3̇ (µm2 min−1)", "γ 8 × 104 (µm)", "Nm 2", "M 10".
- Anastomosis: "A tip cell establishes a connection by moving to a lattice site also occupied by a sprout (possibly itself) or by a vessel." Unconnected sprouts are removed after Tprune. No explicit tip branching rule.

**[Stylianopoulos2012]**, full text (PMC3458380). Quotes:
- "the compressive growth-induced stress in the interior of murine tumors ranged from 2.8 to 60.1 mmHg (0.37–8.01 kPa)"; human tumors "16.4 to 142.4 mmHg (2.2–19.0 kPa)" (upper bounds, conservative material properties).
- Vessel collapse is stated as a mechanism ("collapsing more fragile structures, such as blood and lymphatic vessels"); **no threshold stress is given**. Decompression gave "a 10% increase in diameter" and "a 47% increase in the fraction of perfused blood vessels".

**[Padera2004]**: abstract/press level only — proliferating cancer cells compress intratumour vessels, which reopen when the cells are killed. No threshold value read.

### Proposed mapping to our parameters (own conversions, needs researcher review)

| our parameter (SPEC §2.4) | proposed | unit | source / derivation | status |
|---|---|---|---|---|
| inlet / outlet pressure | 25 / 15 mmHg = 3333 / 2000 | Pa | [Owen2009] Table 3 | sourced |
| blood viscosity | µ0·µrel(R, H), H = 0.45 | Pa·s | [Owen2009] Eqs. (19)–(21) via [Pries2001]; µ0 units to check | sourced, units to verify |
| r_min (pruning) | 1 | µm | [Owen2009] Table 3 RMIN | sourced |
| pruning WSS threshold | 8.33 dyn/cm² = 0.833 | Pa | [Owen2009] Table 3 | sourced (replaces SPEC's "Q = 0" rule with Owen's WSS rule — decision) |
| T_prune (also unconnected-sprout lifetime) | 4000 min = 66.7 | h | [Owen2009] Table 3 | sourced |
| p_sprout (max) | 0.333e-3 /min = 0.02 | 1/h | [Owen2009] Table 4 | sourced |
| K_v (half-saturation) | 0.001 in Owen's VEGF units | — | [Owen2009] Table 4; **not transferable** (our v is normalized differently) | [Assumed — Phase Sweep Range] |
| d_notch (exclusion radius) | 5 × 40 µm = 200 | µm | [Owen2009] Table 1 Rex × Δx | sourced |
| tip motility | 53.3 µm²/min = 3.2e-3 | mm²/h | [Owen2009] Table 4 | sourced (a random-walk diffusivity, not SPEC's speed s_tip — decision) |
| chemotactic sensitivity | 8e4 µm per unit VEGF (Owen units) | — | [Owen2009] Table 4; scale tied to Owen's VEGF units | [Assumed — Phase Sweep Range] |
| r_anast | 40 (one Owen lattice site) | µm | [Owen2009] anastomosis rule | derived |
| σ_collapse | 3.3 kPa (= P_in), sweep 2.0–8.0 kPa | Pa | **no literature threshold**. Derivation: a vessel collapses when external compressive stress exceeds its luminal pressure (15–25 mmHg here); [Stylianopoulos2012] interior stresses 0.37–8.0 kPa (murine) span it | [Assumed — Phase Sweep Range], derivation needs review |
| tip branching (v_branch, T_branch) | — | — | not in [Owen2009]; [Anderson1998] is nondimensional, not yet read | unsourced |

### Caveats
1. Owen's model is on a 40 µm lattice; ours is off-lattice for tips. Motility and exclusion radius carry over as physical quantities; Owen's lattice probabilities do not.
2. Our cell stress `cells.sigma` is an ABM contact stress (Pa) calibrated against [Helmlinger1997] (σ_arrest = 6 kPa). Whether it is comparable to Stylianopoulos' continuum solid stress needs checking before σ_collapse is used.
3. VEGF-dependent constants (K_v, chemotaxis) cannot be copied: Owen's VEGF has its own units and source terms. They need either a dimensional VEGF calibration or a sweep.
4. Owen also adapts radii (Eqs. 1–4, 22). SPEC §2.4 has no radius adaptation; adding it is a separate decision.

## 2026-12-01 — Necrotic volume loss and core cavities (for the step 2.0b re-decision)

Context: after 2.0b (holes = free boundaries, no void sink), Gate 1 re-runs 30–32 leave the plateau at ≈ 336 h (D 1.11 → 1.65 mm by 576 h, all seeds). Theory under test (run 29 hole-area trace): core lysis now opens holes that drive no flow, so the Greenspan balance is lost.

### DOIs checked on Crossref (metadata only)
- [Bull2020] 10.1371/journal.pcbi.1007961 — Bull, Mech, Quaiser, Waters, Byrne. PLoS Comput Biol 16(8):e1007961.
- [Ghaffarizadeh2018] 10.1371/journal.pcbi.1005991 — PhysiCell. PLoS Comput Biol 14(2):e1005991.

### What was actually read
**[Bull2020]**, PMC7455028, first ~40k of 136k characters verbatim; the rest only as a model-written summary (marked).
- Introduction: "During necrosis, the cell membrane collapses causing rapid ejection of cell constituents into extracellular space", "leading to a reduction in cell size as liquid matter disperses into the spheroid."
- Introduction: "Growth will continue until the spheroid reaches an equilibrium size at which the proliferation rate of nutrient-rich cells in the outer shell of the spheroid balances the degradation rate of necrotic material at the spheroid centre."
- Methods (Cell death): a necrotic cell "continues to occupy space, but reduces in size until it is removed from the simulation over a period of τ̄i hours", τ̄i ~ U(0.75τ̄, 1.25τ̄). The value of τ̄ is in S7 Appendix (not read).
- Abstract: proliferation and death generate "an cellular flow of tumour cells from the spheroid rim towards its core" [sic].

**[Ghaffarizadeh2018]**, PMC5841829: the necrosis passages came back **only as a model-written summary — unverified, not citable for specifics until read**. Summary claims: necrotic cells swell (oncosis), lyse past a volume threshold, then lose fluid and solid volume at rates in S1 Text; in hanging-drop spheroids "the innermost portion of the necrotic core developed a network of fluid voids or cracks", "observed with in vitro hanging drop spheroids"; in DCIS "the breast duct compresses the necrotic core to collapse any fluid-filled voids". Volume model attributed to Macklin, Mumenthaler & Lowengrub 2013 (DOI 10.1007/8415_2012_150, not checked).

### What this says about our rule (own reading, needs researcher review)
1. Dormancy in both continuum ([Greenspan1972]) and agent models ([Bull2020]) is a balance between rim proliferation and **necrotic volume loss that draws cells inward**. Our Phase 1 void sink did this; 2.0b removed it for any hole that opens in the core.
2. Necrotic volume is lost **gradually** ([Bull2020]: shrinking over τ̄ hours while still occupying space), not as an instant empty region. The run-28 dump (1 mm² in one step) has no counterpart in either source.
3. Fluid voids or cracks in a free spheroid's core are reported (PhysiCell summary, unverified), so persistent small voids are not unphysical; a rim that abandons a growing central cavity is not reported in what was read.

### Options this suggests (decision for the researcher, after run 29 confirms or refutes the theory)
- **A′. Restore the Phase 1 sink, rate-limited:** a hole not connected to the exterior is a sink again (keeps the Greenspan pull), but at most its area × dt/τ_void per step, so a sealed cavity closes over τ_void instead of one step. τ_void from [Bull2020] τ̄ (S7 Appendix still to be read) or `[Assumed — Phase Sweep Range]`.
- **B′. Gradual necrotic shrinkage:** necrotic cells shrink over τ̄ before removal ([Bull2020]), so lysis never frees a large area at once; keep the Phase 1 void sink. Changes the lysis module, not the flow.
- Both keep 2.0a. Either reverts the 2.0b flow rule.

## 2026-12-01 — [Bull2020] S7 Appendix read: necrosis duration (backs τ_void)

S7 Appendix, Table A (PDF from the publisher, text extracted locally), quoted:
- "τ̄ Average necrosis duration 48 Assumed (hours)"; "τ̄i Necrosis duration for cell i 0.75τ̄ - 1.25τ̄" (i.e. 36–60 h).
- "τ̃ Average critical hypoxic duration 8 - 16 Assumed (hours)" (our T_nec = 6 h is just below).
- Footnote: "Estimated to maintain realistic model behaviour." Time step "1/120" dimensionless = "1/200 - 1/100 (hours)", so one dimensionless time unit is one hour.

Consequence: [Bull2020]'s necrosis duration is itself an assumption, not a measurement, so it supports only the order of magnitude. Our τ_void = 1/k_lys ≈ 33 h lies within ~30 % of their τ̄ = 48 h and inside their per-cell range 36–60 h ± a few hours. Suggested τ_void sweep range: 24–72 h (½× to 1.5× of [Bull2020]'s τ̄), still `[Assumed — Phase Sweep Range]`.

## 2026-12-01 — Phase 2 gaps: what is sourced, what is blocked

### Read
- **[Stylianopoulos2013]** Cancer Res 73(13):3833–3841, DOI 10.1158/0008-5472.CAN-12-4521 (PMC3702668, ~40k of 73k characters verbatim). Abstract: growth-induced solid stress "is on the order of 1.3–13.0 kPa (10–100 mmHg) - high enough to cause compression of fragile blood vessels"; "Elevated compressive solid stress in the interior of the tumor is sufficient to cause the collapse of blood vessels." Methods: "the vascular pressure was taken to be 30 mmHg"; tumour shear modulus 20.0 kPa, normal tissue 10.0 kPa. **No explicit collapse threshold or collapse condition** in the verbatim text. (A 2026 review summarises this line of work as "~10 kPa is sufficient"; secondary, not citable for a value.) DOI not yet checked on Crossref.
- **Perfahl et al.** (3D multiscale angiogenesis chapter, same group as [Owen2009]; full text extracted locally): Poiseuille flow with µ(R, H) = µ0·µrel(R, H), Eq. (3.17), "where m0 [µ0] is a positive constant" — **no value given**; network boundary pressures "inflow (pressures 35...45mmHg)", "outflow (pressures 15...25mmHg)". Bibliographic details not yet confirmed, so not citable yet.

### Consequences for the proposals (2026-12-01 table above)
- **σ_collapse:** still no literature threshold. The derivation (collapse when compressive stress exceeds luminal pressure) now has two pressure anchors: 15–25 mmHg ([Owen2009]) and 30 mmHg ([Stylianopoulos2013]) → 2.0–4.0 kPa, inside the measured 1.3–13 kPa band that "is high enough to cause compression". Proposed default 3.3 kPa, sweep 2.0–8.0 kPa, `[Assumed — Phase Sweep Range]` (unchanged).
- **Inlet/outlet pressures:** [Owen2009] 25/15 mmHg; Perfahl et al. 35–45/15–25 mmHg. Proposed default 25/15, sweep the drop 10–30 mmHg.
- **Plasma viscosity µ0:** unresolved. [Owen2009] Table 3 prints "1.2 (g cm min−2)" (not viscosity units); Perfahl et al. give no value.

### Blocked (publisher access needed; researcher can supply PDFs)
- ~~[Anderson1998]~~, ~~[Pries2001]~~, ~~[Pries1994]~~: PDFs supplied by the researcher 2026-12-01; see the next two entries.

## 2026-12-01 — [Pries1994] and [Pries2001] read (PDFs from the researcher): viscosity law checked

- **[Pries1994]** Circ Res 75(5):904–915, DOI 10.1161/01.RES.75.5.904 (Crossref checked). The combined in vivo law, D in µm:
  Eq. (9) "η_vivo = [1 + (η*0.45 − 1)·((1−H_D)^C − 1)/((1−0.45)^C − 1)·(D/(D−1.1))²]·(D/(D−1.1))²";
  Eq. (10) η*0.45 = 6e^(−0.085D) + 3.2 − 2.44e^(−0.06D^0.645);
  Eq. (5) C = (0.8 + e^(−0.075D))·(−1 + 1/(1 + 10⁻¹¹D¹²)) + 1/(1 + 10⁻¹¹D¹²).
  Derived with "constant values for A and W … (A=0.5, W=1.1 µm)"; it is the in vivo fit below ~20 µm blended into the in vitro law above ~50 µm.
- **Check against our code:** [Owen2009] Eqs. (19)–(21) are the same law written in radius (0.17R = 0.085D, 0.15R = 0.075D). `compute_blood_viscosity.m` matches it term by term, including the singularity at D = 1.1 µm (our error at R ≤ 0.55 µm).
- **Plasma viscosity:** neither paper gives a value (η is relative to plasma throughout). µ_plasma = 1.2 cP stays `[Assumed]`.
- **[Pries2001]** Am J Physiol 281:H1015–H1025: structural adaptation of radii to wall shear, pressure and metabolic stimuli (Table 1: k_p 0.68, k_m 0.70, k_c 2.45, k_s 1.72, τ_ref 0.103 dyn/cm², …). It does **not** contain the viscosity law; [Owen2009] ref. 40 points to it for that. Our model has no radius adaptation (radii are fixed apart from stress collapse). [Owen2009] does adapt radii, so this is a known gap against Owen's model. Not proposed now; a possible later step if perfused networks form but cannot carry flow.

## 2026-12-01 — [Anderson1998] read (PDF from the researcher): branching and anastomosis rules

Bull Math Biol 60(5):857–899, DOI 10.1006/bulm.1998.0042 (Crossref checked). Scales (§3): L = 2 mm, τ = L²/D_c = 1.5 days; D_n = 1e-10 cm² s⁻¹ (= 3.6e-5 mm²/h), χ0 = 2600 cm² s⁻¹ M⁻¹, c0 = 1e-10 M, D_c = 2.9e-7 cm² s⁻¹. Discrete grid 200×200 on [0, 1]², h = 0.005 = 10 µm.

**Branching (§4.1)**, quoted: a tip branches only if "1. The age of the current sprout is greater than some threshold branching age ψ", "2. There is sufficient space locally for a new sprout to form, i.e., branching into a space occupied by another sprout is not possible", "3. The endothelial-cell density is greater than a threshold level n_b, where n_b ∝ 1/c_l,m". Then "each sprout tip has a probability, P_b, of generating a new sprout … dependent on the local TAF concentration". "The branching probabilities have been chosen on a qualitative basis". ψ: "Through trial and error … ψ = 0.5 (equivalent to a dimensional time of 0.75 days)" = 18 h. Fig. 10 (read off the plot): P_b = 0, 0.2, 0.3, 0.4, 1 in bands of x with breakpoints 0.25, 0.445, 0.60, 0.685, i.e. normalised TAF c ≈ 0.28, 0.48, 0.69, 0.80.

**What does not transfer:**
1. P_b is a probability **per time step**, and the time step k is **never given**: the Appendix leaves k symbolic ("t = pk") and §4.2 gives only h. P_b therefore has no rate in h⁻¹.
2. The P_b bands are in TAF normalised to its maximum at the tumour; our v is dimensional and set by our secretion/decay, so the bands need an assumed v_max.
3. Condition 3 has no value for the proportionality constant of n_b.
4. "chosen on a qualitative basis" and "trial and error": all branching values are fitted for morphology, not measured.

**Anastomosis (§4.1)**: "only one of the original sprouts continues to grow (the choice of which is purely random)". Ours stops both tips on tip–tip fusion, so the rules differ.

**Tip motility:** D_n = 3.6e-5 mm²/h is ~90× smaller than the [Owen2009] D_tip = 3.2e-3 mm²/h that we use. This bears on the self/origin re-fusion we measured (a smaller random step makes a tip less likely to wander back onto its own base), but the two models use different discretisations, so the values are not directly comparable.

## 2026-12-02 — [Owen2009] radius adaptation re-read; boom-bust mechanism of runs 43–45

**Adaptation law ([Owen2009] Eqs. 1–3, Table 3; reduced [Pries2001]):** R ← R + ε_t·R·(S_h + S_m − k_s), S_h = log10(τ_w + τ_ref) − k_p·log10 τ_e(P), S_m = k_m·log10(Q_ref/(Q·H) + 1); conducted stimuli are neglected. τ_e(P) = 100 − 86·exp(−5000·[log10(log10 P)]^5.4) ([Owen2009] Eq. 22 = [Pries2001] p. H1017), with P in mmHg and τ in dyn/cm² (log10: at P = 100 mmHg it gives 99.96, a sensible arterial set point; the natural log would not). Valid only for P > 10 mmHg (log log P ≤ 0 below), so `compute_wss_set_point` errors there. Table 3: k_s 1.15, k_p 1, k_m 5/3, τ_ref 0, Q_ref 4e-5 cm³/min, ε_t 1e-4, Rreltol 1e-4, R in [1, 50] µm.

**ε_t:** Owen's stop rule max |ΔR/R| < Rreltol is |S| < Rreltol/ε_t. Measured: the converged radius depends only on that stimulus tolerance, not on ε_t (single vessel, error vs the fzero root −0.78 %, −0.08 %, −0.008 % at |S| < 1e-2, 1e-3, 1e-4, identical for ε_t = 1e-2 and 1e-3). ε_t = 1e-4 costs ~57 ms × thousands of iterations per time step on a run-45 network; 1e-2 converges in ~500.

**Single-vessel S_tot(R) is not monotonic** (L = 0.8 mm, 25/15 mmHg): a stable root near 10 µm and an unstable one above 20 µm where S_m vanishes — the known high-flow instability of the reduced law.

**Boom-bust mechanism (runs 44, 45; deterministic replays, bitwise equal to the saved snapshots):** WSS pruning (τ < 0.833 Pa for 66.7 h) removes flowing sprout bridges — e.g. a segment carrying Q = 3.3e-7 mm³/s at τ = 0.058 Pa. No flowing sprout segment reaches wss_crit at any snapshot (max 0.34 Pa; parents 1.11 Pa). Connectivity collapses (run 45: 514 → 11 sprout segments; run 44: 748 → 31); the O2 source is binary per node, so median cell O2 falls 0.35 → 0.02; supply off ≥ T_nec = 6 h gives a necrosis wave; lysis removes the cohort together ~80 h later (ln(1/0.09)/k_lys: area fraction 0.3² at r_min_frac 0.3); every count drop comes 72–108 h after a wave. Refuted: stress closure (reopening or resetting all radii to r0 restores no flow); the weaker gradient of our geometry (P_in 45 mmHg: still 0/273 sprouts above crit, max 0.40 Pa); missing adaptation (at the adapted equilibrium sprouts widen 4 → 16.5 µm but τ median is 0.015 Pa, 0/273 above crit). Owen 2009 reports the same behaviour: "periods of relative stagnation followed by sudden expansions in tumour size".

**Stimulus breakdown at the adapted equilibrium (2026-12-02, run 45 network at 336 h, medians):** parents r0 10.7 µm, τ_w 11.1 vs τ_e 16.5 dyn/cm², S_h −0.18, S_m 1.33, Q·H/Q_ref 0.19. Flowing sprouts ≥ 25 µm (138 of 273): τ_w 0.043, S_h −2.59, S_m 3.74, Q·H/Q_ref 0.0058, ΔP 1.4e-4 mmHg. Every group sits at S_tot ≈ 0. Q_ref: [Owen2009] Table 3 4e-5 cm³/min = 40 nL/min; [Pries2001] Table 1 fitted 0.198 ± 0.030 nL/min (also k_m 0.70, k_s 1.72, with conducted stimuli k_c 2.45). With Pries' Q_ref the widest sprouts would have S_m ≈ 0.45. Researcher decision: adaptation not used in the time step (docs/PHASE2_PLAN.md 2.11b).
