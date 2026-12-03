<!-- Placeholders: every unknown is marked _[TBD]_ with an HTML comment saying what goes there; grep "TBD" to find them. -->

<div align="center">

# Emergent Dormancy and the Angiogenic Switch
### A hybrid PDE–agent-based model of avascular tumour growth, angiogenesis and vascular remodelling

**Jacob Frusher**

![MATLAB / Octave](https://img.shields.io/badge/MATLAB%20%2F%20Octave-8.4-0076A8)
![Tests](https://img.shields.io/badge/tests-65%2F65%20passing-2ea44f)
![Coverage](https://img.shields.io/badge/line%20coverage%20(src%2F)-100%25-2ea44f)
![Phase 1](https://img.shields.io/badge/Phase%201-complete-2ea44f)
![Phase 2](https://img.shields.io/badge/Phase%202-closing-dbab09)
![Phase 3](https://img.shields.io/badge/Phase%203-planned-lightgrey)
![Code licence](https://img.shields.io/badge/code-MIT-blue)
![Docs licence](https://img.shields.io/badge/text%20%26%20figures-CC%20BY%204.0-blue)

<img src="docs/readme/growth.gif" width="420" alt="Animation: a tumour (green proliferating, orange hypoxic, grey necrotic cells) between two parent vessels; sprouts grow towards it, perfuse it, are pruned, and the tumour grows and collapses in cycles.">

<sub><b>Run 45</b> (angiogenesis, seed 3), one frame per 48 h snapshot. Cells: <span>green</span> proliferating, orange hypoxic, grey necrotic. Vessels: dark red parents, red perfused sprouts, pink unperfused sprouts.</sub>

</div>

---

## Abstract

**Background.** Solid tumours can stall at 1–2 mm, limited by how far oxygen diffuses, until they recruit
a blood supply: the *angiogenic switch* [Folkman 1971]. Here the switch is not imposed as a size or time
threshold: dormancy, vessel recruitment and renewed growth must emerge from
coupled transport, cell rules and vessel mechanics.

**Methods.** A 2D hybrid model on a 6 × 6 mm tissue slice couples (i) quasi-steady oxygen and transient
VEGF reaction–diffusion fields on a 20 µm finite-volume grid, (ii) an off-lattice agent-based model of
tumour cells (proliferation, hypoxic arrest, necrosis, lysis, contact mechanics), (iii) an incompressible
tissue flow with surface tension that closes the space freed by lysis, and (iv) a vessel graph with
Poiseuille flow, stress-induced collapse, shear-stress pruning, VEGF-driven sprouting, branching and
anastomosis [Owen 2009; Anderson & Chaplain 1998]. Every run is seeded and bitwise reproducible, is
recorded with a stated hypothesis and committed code, and feeds a registry of evidence decisions (D1–D13)
with seed statistics.

**Results.** Without vessels the tumour reaches a dormant plateau at D = 1.10 mm lasting 288 ± 24 h
(n = 3, 95 % CI [228, 348]). Its length is set by tissue surface tension (one-way ANOVA F(2, 6) = 246,
p = 1.7 × 10⁻⁶) and is grid-converged. With angiogenesis, perfused sprouts reach the tumour during
dormancy and growth restarts 312–492 h earlier than in the matched-seed control on every seed. After the
switch, growth is not steady: shear-stress pruning removes the low-flow sprout bridges, oxygen supply
collapses, and a synchronous necrosis wave is lysed about 84 h later, so the tumour grows and crashes
in cycles (11 crashes in 3 runs, each preceded by a necrosis wave). The phase diagram of growth
regimes over the angiogenic and mechanical parameters is _[TBD]_. <!-- TBD: Phase 3 headline result (regimes, boundaries, dimensionless collapse) -->

**Conclusions.** _[TBD]_ <!-- TBD: conclusions once Phase 3 answers RQ1–RQ3 -->

---

## Key findings so far

| # | Finding | Evidence |
|---|---|---|
| 1 | An avascular dormant plateau emerges at D ≈ 1.1 mm and lasts 288 ± 24 h across seeds | [D1](docs/report/decisions/DECISIONS.md), [D9](docs/report/decisions/DECISIONS.md) |
| 2 | Tissue surface tension sets how long dormancy lasts; the plateau size does not depend on it | [D2](docs/report/decisions/DECISIONS.md) |
| 3 | The dormant phase is converged in grid spacing (dx 20 → 10 µm: D +0.6 %) | [D5](docs/report/decisions/DECISIONS.md), [D10](docs/report/decisions/DECISIONS.md) |
| 4 | Instant collapse of sealed cavities caused an artificial necrosis wave; a rate-limited void sink removes it | [D6](docs/report/decisions/DECISIONS.md)–[D8](docs/report/decisions/DECISIONS.md) |
| 5 | Angiogenesis restarts growth 312–492 h before the matched avascular control, on 3 of 3 seeds | [D12](docs/report/decisions/DECISIONS.md) |
| 6 | After the switch the tumour grows and crashes in cycles: pruning → loss of perfusion → necrosis wave → lysis ~84 h later | [D13](docs/report/decisions/DECISIONS.md) |
| 7 | Structural radius adaptation [Owen 2009] does not rescue the pruned sprouts: it widens them but lowers their shear | [Phase 2 plan §2.11b](docs/PHASE2_PLAN.md) |
| 8 | _[TBD]_ | <!-- TBD: grid refinement in the Phase 2 geometry (run 46) --> |
| 9 | _[TBD]_ | <!-- TBD: Phase 3 regime map and scaling collapse --> |

---

## Research questions

- **RQ1 — Phase taxonomy.** Which growth regimes emerge across metabolic demand, angiogenic drive and vessel
  compliance (diffusion-limited dormancy, aborted or oscillatory sprouting, vascular breakout)? — _[TBD]_ <!-- TBD: answer -->
- **RQ2 — Dimensionless collapse.** Do regime boundaries collapse onto Da<sub>O₂</sub>, Π<sub>VEGF</sub> and Π<sub>σ</sub>? — _[TBD]_ <!-- TBD: answer -->
- **RQ3 — Growth scaling crossover.** How does the exponent α in N(t) ∝ t<sup>α</sup> change across the switch? — _[TBD]_ <!-- TBD: answer -->

---

## Model

<p align="center">
  <img src="docs/readme/domain_fields.png" width="900" alt="Oxygen and VEGF fields at 432 h in run 52 (final model), with the two parent vessels at x = 3 and 5 mm and perfused sprouts inside the tumour.">
</p>
<p align="center"><sub><b>Geometry and fields</b> (run 52, final model at 8 mm, t = 432 h). Two parent vessels run vertically at x = 3.0 and 5.0 mm with pressure falling from 25 mmHg (y = 0) to 15 mmHg (y = 8 mm); white lines are perfused vessels, here also a tangle of perfused sprouts inside the tumour. Left: oxygen, depleted inside the tumour. Right: VEGF, secreted by hypoxic cells and decaying within ~0.23 mm.</sub></p>

### Coupling

```mermaid
flowchart LR
    subgraph ABM["Tumour cells (agents)"]
        S["States: proliferating /<br/>hypoxic / necrotic"]
        D["Division, lysis"]
        M["Contact mechanics<br/>→ solid stress σ"]
    end
    subgraph PDE["Continuum fields"]
        O["Oxygen c<br/>(quasi-steady)"]
        V["VEGF v<br/>(backward Euler)"]
    end
    subgraph VAS["Vessel graph"]
        F["Poiseuille flow"]
        C["Stress collapse"]
        P["Shear-stress pruning"]
        SP["Sprouting, branching,<br/>migration, anastomosis"]
    end
    TF["Tissue flow +<br/>surface tension"]

    O -->|"c < c_hyp, c < c_nec"| S
    S -->|"hypoxic cells secrete"| V
    V -->|"sprout rate, chemotaxis"| SP
    SP --> F
    M -->|"σ"| C
    C --> F
    F -->|"wall shear stress"| P
    F -->|"flowing vessels = O₂ source"| O
    D -->|"freed area"| TF
    TF -->|"cell displacement"| ABM
    M -->|"σ > σ_arrest: arrest"| S
```

### Governing equations

| Component | Equation / rule | Source |
|---|---|---|
| Oxygen (quasi-steady) | $-D_c\nabla^2 c + (U + \mathcal{P})\,c = \mathcal{P}\,c_{\mathrm{blood}}$, with $U = k_c\,\phi_v + \lambda_H H$, $\mathcal{P} = P_c\,\chi_v + P_H H$ | [Owen 2009] Eq. 5; [Grote 1977] for $D_c$ |
| VEGF | $\partial_t v = D_v\nabla^2 v + k_s\,\phi_{\mathrm{hyp}}\,\rho(c) - (k_v\chi_v + \lambda_v)\,v$ | [Owen 2009]; [Mac Gabhann 2004] for $D_v$ |
| Cell states | proliferating if $c \ge c_{\mathrm{hyp}} = 0.25$ (~10 mmHg) and $\sigma < \sigma_{\mathrm{arrest}} = 6$ kPa; necrotic after $T_{\mathrm{nec}} = 6$ h with $c < c_{\mathrm{nec}} = 0.05$ | [Höckel & Vaupel 2001]; [Helmlinger 1997] |
| Division, lysis | divide at $T_{\mathrm{cycle}} = 24$ h; necrotic area decays at $k_{\mathrm{lys}} = 0.03\ \mathrm{h^{-1}}$ | assumed (labelled in the parameter table) |
| Cell mechanics | centre-based repulsion and weak adhesion; stress = overlap strain × 1 kPa | [Drasdo & Höhme 2005] |
| Tissue flow | $\mathbf{u}\,\Delta t = -\nabla\Phi$, $\nabla^2\Phi = q$ in the tumour, $\Phi = \gamma\,\Delta t\,\kappa$ on its boundary | [Greenspan 1972, 1976]; [Bull 2020] |
| Vessel flow | Poiseuille, $R_{\mathrm{hyd}} = 8\mu L/(\pi r^4)$, in vivo viscosity law | [Owen 2009] Eqs. 19–21; [Pries 1994] |
| Collapse | $r_{\mathrm{eff}} = r_0\max(0,\,1 - \sigma/\sigma_{\mathrm{collapse}})$ | [Stylianopoulos 2012] |
| Pruning | remove a segment with wall shear stress below 0.833 Pa for 66.7 h | [Owen 2009] Table 3 |
| Sprouting | probability $\Delta t\, p_{\mathrm{sprout}}\, v/(v + K_v)$ at perfused nodes, Delta–Notch exclusion 0.2 mm | [Owen 2009] Eq. 7 |
| Tip migration, branching | $d\mathbf{x} = \chi\nabla v\,dt + \sqrt{2D_{\mathrm{tip}}dt}\,\boldsymbol{\xi}$; branch after 18 h | [Owen 2009]; [Anderson & Chaplain 1998] |

Full derivations, parameter values with units and sources, and the code-to-equation map are in
[`SPEC.md`](SPEC.md), [`docs/PARAMETER_TABLE.md`](docs/PARAMETER_TABLE.md) and the thesis Methods chapter
(branch `claude/latex-report`, `report/chapters/02_methods.tex`).

---

## Verification

Each physics module is checked against an analytical limit or a conservation law before it is used.

| Science test | Reference | Measured agreement |
|---|---|---|
| [`test_krogh_diffusion_limit`](tests/science/test_krogh_diffusion_limit.m) | 1D slab and radial O₂ diffusion–consumption | 1D max error 7.1 × 10⁻⁴; hypoxic depth 134.4 vs 133.7 µm; radial onset 251.0 vs 254.1 µm |
| [`test_mass_conservation`](tests/science/test_mass_conservation.m) | zero-flux global balance | O₂ residual 6.1 × 10⁻¹⁴; VEGF 2.4 × 10⁻¹⁴; pure-diffusion drift 4.6 × 10⁻¹² after 100 steps |
| [`test_vegf_steady_profile`](tests/science/test_vegf_steady_profile.m) | line source, $v \propto e^{-\lvert x\rvert/L}$ | decay length 0.2280 vs 0.2279 mm; peak 0.0632 vs 0.0633 |
| [`test_surface_tension_relaxation`](tests/science/test_surface_tension_relaxation.m) | Laplace–Young, one-phase Hele-Shaw mode decay | passes |
| [`test_mask_grid_independence`](tests/science/test_mask_grid_independence.m) | same cells, dx 10 vs 20 µm | identical tumour mask |
| [`test_poiseuille_network`](tests/science/test_poiseuille_network.m) | Kirchhoff at every junction | 4.9 × 10⁻¹⁴ of the largest flow |
| [`test_vessel_collapse`](tests/science/test_vessel_collapse.m) | closure above σ<sub>collapse</sub>, flow diverts | passes, flow conserved |
| [`test_anastomosis_perfusion`](tests/science/test_anastomosis_perfusion.m) | a sprout fuses artery to vein and carries flow | blind 5 × 10⁻¹⁹, fused 1.2 × 10⁻⁵ mm³/s; Kirchhoff 6 × 10⁻¹² |
| [`test_radius_adaptation`](tests/science/test_radius_adaptation.m) | root of the adaptation stimulus; ε<sub>t</sub>-independence | single vessel within 0.8 %; network radii agree to 1.2 × 10⁻⁴ |
| [`test_seed_determinism`](tests/science/test_seed_determinism.m) | identical params + seed | bitwise identical (66 cells; 314 sprout nodes with angiogenesis) |

The suite (unit and science tests) passes 65/65 with 100 % line coverage over `src/` (2026-12-02; the
~40 min Krogh test is run separately). Grid refinement with the parent vessels moved: _[TBD]_ <!-- TBD: run 46 result -->

---

## Results

### Phase 1 — Avascular dormancy

<p align="center">
  <img src="results/runs/20261201T222016Z_f413a36a/figures/spatial_snapshots.png" width="900" alt="Avascular tumour at four times: a small disc grows into a 1.1 mm plateau with a necrotic core, then fingers outwards.">
</p>
<p align="center"><sub><b>Avascular control</b> (run 40, seed 1, no sprouting). Green proliferating, orange hypoxic, grey necrotic. The tumour plateaus at ~1.1 mm with a necrotic core (432 h); the edge then breaks into lobes, which by 1200 h have grown along the oxygen-rich parent vessels at x = 2 and 4 mm.</sub></p>

<table>
<tr>
<td width="50%"><img src="docs/report/decisions/figures/D1.png" alt="Diameter against time for three seeds with the dormant window marked."><br><sub><b>D1 — Dormant window on every seed.</b> Dormant window 288 ± 24 h, 95 % CI [228, 348], at D = 1.10 mm (n = 3).</sub></td>
<td width="50%"><img src="docs/report/decisions/figures/D2.png" alt="Dormant-window length against surface tension."><br><sub><b>D2 — Surface tension sets dormancy.</b> Window 288, 540 and ≥ 900 h at γ = 3 × 10⁻⁵, 10⁻⁴, 3 × 10⁻⁴ mm³/h; F(2, 6) = 246, p = 1.7 × 10⁻⁶.</sub></td>
</tr>
<tr>
<td><img src="docs/report/decisions/figures/D10.png" alt="Grid refinement comparison."><br><sub><b>D10 — Grid refinement.</b> dx 10 µm: window 204 h (seeds 240–276 h), D in window +0.6 %.</sub></td>
<td><img src="docs/report/decisions/figures/D8.png" alt="Necrosis and hole area with the instant and rate-limited void sink."><br><sub><b>D8 — Rate-limited void sink.</b> Largest 12 h necrotic gain 2 076 → 561 cells; no one-step cavity collapse.</sub></td>
</tr>
</table>

### Phase 2 — Vascular network and the angiogenic switch

<p align="center">
  <img src="docs/readme/vessel_snapshots.png" width="950" alt="Tumour and vessel network at 336, 432, 480 and 816 h in run 45.">
</p>
<p align="center"><sub><b>Run 45</b> (seed 3). 336 h: perfused sprouts (red) enter the tumour. 432 h: the tumour has nearly doubled (4 987 → 9 448 cells). 480 h: the bridges have been pruned, the starved cohort has died and been lysed, and 2 855 cells remain. 816 h: a new network supports a much larger tumour.</sub></p>

<table>
<tr>
<td width="50%"><img src="docs/report/decisions/figures/D12.png" alt="Total cells against time for angiogenesis and matched controls."><br><sub><b>D12 — Angiogenesis restarts growth.</b> Restart (cells > 1.5× the 288 h count) at 324 / 516 / 348 h vs 816 / 828 / 708 h in the matched controls.</sub></td>
<td width="50%"><img src="docs/report/decisions/figures/D11.png" alt="Avascular control with the parent vessels at x = 2.0 and 4.0 mm."><br><sub><b>D11 — Control with the parent vessels moved to x = 2.0 / 4.0 mm.</b> Windows 288 / 312 / 192 h at D = 1.117 / 1.113 / 1.117 mm.</sub></td>
</tr>
</table>

<p align="center">
  <img src="docs/report/decisions/figures/D13.png" width="950" alt="Cells, necrotic cells and perfused sprout segments against time in runs 43-45, with waves and crashes marked.">
</p>
<p align="center"><sub><b>D13 — Boom and bust.</b> Top: cells, with each crash marked. Middle: necrotic cells. Bottom: perfused sprout segments. Dotted lines: onset of each necrosis wave. The first crash after a wave follows 60–108 h later (84 h in 5 of 8), the time lysis needs to clear the dead cohort.</sub></p>

<p align="center">
  <img src="docs/readme/network.png" width="850" alt="Total cells, sprout length (all and perfused) and independent vessel loops against time in runs 43-45.">
</p>
<p align="center"><sub><b>The network cycles with the tumour</b> (runs 43–45, every 48 h snapshot). Sprout length and the number of independent loops (E − V + C; each anastomosis adds one) build up and then collapse. Run 43: 227 mm and 181 loops at 480 h, down to 27 mm and 14 loops at 576 h. The network peaks and collapses before the cells do, so each network collapse is followed by a crash in cell count, as the D13 mechanism predicts. Only part of the network carries flow (dashed): at the run 43 peak, 48 of 227 mm.</sub></p>

<p align="center">
  <img src="docs/readme/kymograph.png" width="850" alt="Kymograph of the dominant cell state against distance from the tumour centroid and time for runs 43-45.">
</p>
<p align="center"><sub><b>Kymograph</b>: the most numerous cell state at each distance from the centroid (40 µm bins, 2 dx) and snapshot (48 h). Black: R<sub>eff</sub> of the closed tumour mass. After each network collapse, a necrotic core opens (run 43, 528–576 h, r ≲ 0.8 mm) and is cleared at the next crash. Cells extend well beyond R<sub>eff</sub> (to ~3 mm): these are cells outside the closed mass.</sub></p>

**Mechanism of the boom and bust.** Deterministic replays of runs 44 and 45 (bitwise equal to the
recorded snapshots) show that no flowing sprout ever reaches the pruning shear stress (largest 0.34 Pa
against 0.833 Pa; parent vessels 1.11 Pa). Pruning therefore removes the bridges that carry flow, the
sprout network collapses (run 45: 514 → 11 segments), oxygen delivery stops, and median cell oxygen falls
from 0.35 to 0.02. Ruled out: stress closure, the pressure gradient of the geometry, and missing radius
adaptation. With [Owen 2009] adaptation the sprouts widen to a median 25 µm but their shear falls to
0.04–1.4 dyn/cm², because a bridge's flow is fixed by the rest of the network and τ ∝ Q/R³. Owen et al.
report the same pattern: "periods of relative stagnation followed by sudden expansions in tumour size".

### Phase 3 — Phase diagrams and scaling

<!-- TBD: replace with the Phase 3 figures (regime map over p_sprout/K_v × σ_collapse, scaling collapse, growth exponents) -->
| Regime map | Dimensionless collapse | Growth exponents across the switch |
|---|---|---|
| _[TBD]_ | _[TBD]_ | _[TBD]_ |

Planned first sweep: p<sub>sprout</sub>/K<sub>v</sub> × σ<sub>collapse</sub>, 4 levels each, 3 seeds per point (48 runs) on an
8 mm domain, after weighting vessel oxygen release by radius as in [Owen 2009] Eq. 5
([plan](docs/PHASE3_PLAN.md)).

---

## Provenance

Every result above comes from a recorded run: a hypothesis stated before the run, committed simulation code,
a manifest with the git commit and parameter hash, a per-run report, and a row in
[`results/run_log.csv`](results/run_log.csv). The reasoning for each run is in
[`docs/EXPERIMENT_LOG.md`](docs/EXPERIMENT_LOG.md), and the statistics behind every decision are regenerated
from the records into [`docs/report/decisions/DECISIONS.md`](docs/report/decisions/DECISIONS.md). README figures
are rebuilt by [`analysis/build_readme_assets.m`](analysis/build_readme_assets.m).

---

## References

- Anderson, A. R. A. & Chaplain, M. A. J. (1998). Continuous and discrete mathematical models of tumor-induced angiogenesis. *Bull. Math. Biol.* 60, 857–899.
- Folkman, J. (1971). Tumor angiogenesis: therapeutic implications. *N. Engl. J. Med.* 285, 1182–1186.
- Owen, M. R., Alarcón, T., Maini, P. K. & Byrne, H. M. (2009). Angiogenesis and vascular remodelling in normal and cancerous tissues. *J. Math. Biol.* 58, 689–721.
- Pries, A. R., Reglin, B. & Secomb, T. W. (2001). Structural adaptation of microvascular networks: functional roles of adaptive responses. *Am. J. Physiol. Heart Circ. Physiol.* 281, H1015–H1025.
- All other sources, with DOIs: [`CITATION.bib`](CITATION.bib).

---

## Licence

Code: [MIT](LICENSE). Text, figures and run records: [CC BY 4.0](LICENSE-docs). © 2026 Jacob Frusher.
