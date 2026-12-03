# SPEC.md — Hybrid PDE–ABM Tumor Angiogenic Switch & Scaling-Law Simulation Engine

## 1. Scientific Objective & Central Research Hypothesis
### 1.1 Overview
This repository implements a mechanistic, 2D hybrid continuum–discrete simulation engine in **MATLAB** to investigate the **tumor angiogenic switch**—the biophysical transition where an avascular micrometastasis shifts from a diffusion-limited dormant plateau (~1–2 mm diameter) to sustained, vascularized expansion.

Rather than imposing a hardcoded switch threshold (e.g., triggering angiogenesis once tumor radius exceeds $R_{\text{crit}}$), vascularization, perfusion, and growth-regime transitions emerge organically from coupled:
1. **Reaction–diffusion transport** of oxygen ($O_2$) and tumor angiogenic factors ($\text{VEGF}$).
2. **Discrete agent-based tumor cell dynamics** (proliferation, quiescence, hypoxia, necrosis, and mechanical crowding).
3. **Dynamic endothelial sprouting, anastomosis, and stress-induced vessel pruning.**

### 1.2 Primary Research Questions (Angle 3: Emergent Phase Diagrams & Scaling Laws)
* **RQ1 (Phase Taxonomy):** Across parameter sweeps of metabolic demand, angiogenic drive, and mechanical vessel compliance, what distinct macroscopic growth regimes emerge (e.g., *Diffusion-Limited Dormancy*, *Aborted/Oscillatory Sprouting*, and *Vascularized Breakout*)?
* **RQ2 (Dimensionless Collapse):** Do regime boundaries collapse cleanly onto low-dimensional **dimensionless groups** (e.g., oxygen Damköhler number $\text{Da}_{O_2}$, VEGF recruitment ratio $\Pi_{\text{VEGF}}$, and solid-stress compliance ratio $\Pi_{\sigma}$)?
* **RQ3 (Growth Scaling Crossover):** How does the temporal scaling exponent $\alpha$ in $N(t) \propto t^{\alpha}$ (or $R_{\text{eff}}(t) \propto t^{\beta}$) shift before, during, and after functional vascular loop formation (anastomosis)?

---

## 2. Mathematical & Computational Formulation

### 2.1 Spatial Domain & Discretization
* **Domain:** 2D tissue slice $\Omega = [0, L_x] \times [0, L_y]$ with $L_x = L_y = 6.0\text{ mm}$ (sufficient to capture a 1–2 mm avascular plateau plus surrounding host microvasculature without boundary artifacts).
* **Continuum Grid:** Uniform Cartesian finite-volume / finite-difference mesh with spacing $\Delta x = \Delta y = 20\ \mu\text{m}$ ($300 \times 300$ grid nodes, matching typical mammalian cell diameter ~15–20 $\mu\text{m}$).
* **Time Stepping (Operator Splitting):**
  * Macroscopic ABM & vascular update step: $\Delta t_{\text{bio}} = 0.5\text{ h}$.
  * Continuum PDE substep: $\Delta t_{\text{pde}}$ governed by explicit CFL stability $\Delta t_{\text{pde}} \le 0.25 \frac{\Delta x^2}{\max(D_{O_2}, D_V)}$ (or solved via Alternating Direction Implicit [ADI] / quasi-steady-state relaxation where appropriate, strictly guarded in `src/pde/`).

---

### 2.2 Continuum Layer (`src/pde/`)
Two coupled reaction–diffusion fields evolve on the 2D grid:

#### A. Oxygen Concentration $c(\mathbf{x}, t)$ $[\text{mol/m}^3 \text{ or normalized } [0,1]]$
$$\frac{\partial c}{\partial t} = D_c \nabla^2 c + S_c(\mathbf{x}, t) - U_c(\mathbf{x}, t) c$$
* **Diffusion:** $D_c \approx 2.0 \times 10^{-9}\ \text{m}^2/\text{s}$ (`[Grote1977]`).
* **Vascular Source $S_c$:** Extravasation from perfused vessel segments weighted by local vessel permeability $P_c$, surface area density, and local vessel perfusion capacity $Q_v(\mathbf{x}, t)$:
  $$S_c(\mathbf{x}, t) = \sum_{v \in \mathcal{V}_{\text{perf}}(\mathbf{x})} P_c \, \psi(Q_v) \, (c_{\text{blood}} - c(\mathbf{x}, t))$$
  *(Note: Non-perfused blind-ended sprouts have $Q_v = 0$ and deliver zero oxygen until anastomosed into a closed flow path).*
* **Cellular Uptake $U_c$:** Michaelis–Menten or state-weighted linear consumption across viable tumor cells ($\rho_{\text{prolif}}, \rho_{\text{quiesc}}$) plus baseline host tissue uptake $\lambda_{c,\text{host}}$.

#### B. VEGF / Tumor Angiogenic Factor Concentration $v(\mathbf{x}, t)$ $[\text{nM or normalized}]$
$$\frac{\partial v}{\partial t} = D_v \nabla^2 v + S_v(\mathbf{x}, t) - U_v(\mathbf{x}, t) v - \lambda_v v$$
* **Diffusion & Natural Decay:** $D_v \approx 1.0 \times 10^{-11}\ \text{m}^2/\text{s}$, decay rate $\lambda_v$ (`[MacGabhann2004]`, `[Owen2009]`).
* **Hypoxic Secretion $S_v$:** Triggered when local oxygen falls below the hypoxic threshold $c_{\text{hyp}}$ (and above necrotic threshold $c_{\text{nec}}$):
  $$S_v(\mathbf{x}, t) = k_{\text{sec}} \, \rho_{\text{hyp}}(\mathbf{x}, t) \, \frac{c_{\text{hyp}} - c}{c_{\text{hyp}} - c_{\text{nec}}}$$
* **Endothelial Uptake $U_v$:** Internalization by active tip and stalk endothelial cells (`[Anderson1998]`).
* **Boundary Conditions:** Zero-flux Neumann ($\mathbf{n} \cdot \nabla c = 0$, $\mathbf{n} \cdot \nabla v = 0$) on $\partial \Omega$, with far-field host parent vessels supplying baseline oxygen.

---

### 2.3 Discrete Tumor Cell ABM Layer (`src/abm/`)
* **Representation:** Off-lattice center-based agents (or hybrid lattice-occupancy with continuous repulsion forces) initialized as a small avascular spheroid cluster ($R_0 \approx 150\ \mu\text{m}$, ~150–200 cells) at the domain center, surrounded by two parent host vessels at $x = 2.0\text{ mm}$ and $x = 4.0\text{ mm}$ (0.8/5.2 mm until 2026-12-01: VEGF, decay length 0.23 mm, never reached them; see docs/PHASE2_PLAN.md 2.10).
* **Cell Phenotypic States:**
  1. **Proliferative (`STATE_PROLIF = 1`):** $c(\mathbf{x}_i) \ge c_{\text{hyp}}$ and local mechanical compressive stress $\sigma_i < \sigma_{\text{arrest}}$. Advances internal cell-cycle timer $\tau_i$; divides when $\tau_i \ge T_{\text{cycle}}$.
  2. **Quiescent / Hypoxic (`STATE_HYPOX = 2`):** $c_{\text{nec}} \le c(\mathbf{x}_i) < c_{\text{hyp}}$ (or stress-arrested). Halts cell-cycle progression and secretes VEGF. Reversible if re-oxygenated.
  3. **Necrotic (`STATE_NECROTIC = 3`):** $c(\mathbf{x}_i) < c_{\text{nec}}$ sustained for duration $> T_{\text{nec}}$. Irreversible; ceases oxygen consumption and VEGF secretion, undergoes slow volume dissolution/clearance at rate $k_{\text{lys}}$.
  *Added 2026-12-02 (docs/RESEARCH_PLAN.md 1.2):* viable cells also die by apoptosis at rate $k_{\text{apo}}$ (entering state 3 and the same clearance); the cycle timer advances at speed $\frac{c}{c+K_{\text{cyc}}}\cdot\frac{c_{\text{blood}}+K_{\text{cyc}}}{c_{\text{blood}}}$; the host capillary bed under the tumour footprint regresses at rate $k_{\text{reg}}$ (co-option, `[Holash1999]`).
* **Mechanical Crowding & Solid Stress (`compute_solid_stress.m`):**
  * Pairwise short-range repulsive Hertz/Morse forces resolve cell-cell overlap (`[Drasdo2005]`).
  * Local compressive solid stress tensor/scalar $\sigma(\mathbf{x})$ is projected onto the continuum grid via kernel density / virial stress summation so vascular segments experience local mechanical compression.

---

### 2.4 Dynamic Vascular Network Layer (`src/vasculature/`)
* **Data Structure:** Graph representation (`state.vessels`) consisting of nodes (`id`, `pos`, `pressure`, `is_parent`) and directed/undirected edges (`node_a`, `node_b`, `radius`, `perfusion_Q`, `is_tip`, `age`, `stress_load`).
* **Mechanisms:**
  1. **Sprout Initiation (`step_sprouting.m`):** Existing vessel nodes with $v(\mathbf{x}) > v_{\text{thresh}}$ and local compressive stress $\sigma(\mathbf{x}) < \sigma_{\text{sprout\_max}}$ initiate a new tip cell with probability $p_{\text{sprout}} \Delta t_{\text{bio}} \frac{v}{v + K_v}$, subject to a minimum lateral spacing exclusion distance $d_{\text{notch}}$ (modeling Delta-Notch lateral inhibition).
  2. **Chemotactic Tip Migration & Branching:** Tip nodes advance at speed $s_{\text{tip}}$ biased up $\nabla v$ plus persistent random walk jitter (`[Anderson1998]`). Tip branching occurs stochastically when $v(\mathbf{x})$ exceeds $v_{\text{branch}}$ and sprout age exceeds $T_{\text{branch}}$.
  3. **Anastomosis (Loop Closure):** When an advancing tip comes within capture radius $r_{\text{anast}}$ of another vessel node or segment, it fuses to form a junction, converting blind-ended sprouts along the connected path into perfusable vessels.
  4. **Perfusion & Stress-Induced Vessel Collapse (`update_vessel_perfusion.m`):**
     * Connected components linking inlet and outlet parent vessels conduct blood flow (solved via Poiseuille resistor network $\Delta P = R_{\text{hyd}} Q$, where $R_{\text{hyd}} \propto r^{-4}$).
     * **Solid-Stress Feedback:** Local tumor compressive stress $\sigma(\mathbf{x})$ reduces effective vessel radius $r_{\text{eff}} = r_0 \max\left(0, 1 - \frac{\sigma}{\sigma_{\text{collapse}}}\right)$ (`[Jain2014]`, `[Stylianopoulos2012]`).
     * **Pruning:** Vessel segments whose wall shear stress stays below $\tau_{\text{crit}}$ (which includes $Q_v = 0$ and collapse) for longer than $T_{\text{prune}}$ regress and are removed (`[Owen2009]`; replaces the original $Q_v = 0$ / $r_{\text{eff}} \le r_{\text{min}}$ rule).
     * **Radius adaptation (implemented and tested 2026-12-02; not in the time step by researcher decision, see docs/PHASE2_PLAN.md 2.11b):** flowing segments relax to the reduced structural-adaptation equilibrium of `[Owen2009]` Eqs. 1–3 (`[Pries2001]`, conducted stimuli neglected), iterated with flow and stress collapse until max |ΔR/R| < R_reltol (`src/engine/relax_vessel_network.m`).

---

## 3. Core MATLAB Data Contracts (`state` & `params`)

### 3.1 `params` Struct (`config/default_params.m`)
Grouped cleanly by subsystem with explicit units documented inline:
* `params.domain`: `Lx`, `Ly`, `dx`, `dy`, `Nx`, `Ny`
* `params.time`: `t_end`, `dt_bio`, `dt_pde`, `save_interval`
* `params.pde`: `D_c`, `P_c`, `c_blood`, `lambda_c_host`, `k_uptake_c`, `K_m_c`, `D_v`, `k_sec_v`, `k_uptake_v`, `lambda_v`
* `params.abm`: `R0`, `N0`, `r_cell`, `T_cycle`, `c_hyp`, `c_nec`, `T_nec`, `k_lys`, `k_repulsion`, `sigma_arrest`
* `params.vasc`: `v_thresh`, `p_sprout`, `K_v`, `d_notch`, `s_tip`, `sigma_vegf_bias`, `r_anast`, `r0_vessel`, `sigma_collapse`, `T_prune`
* `params.seed`: uint32 deterministic RNG seed

### 3.2 `state` Struct (Passed Between Single-Role Modules)
```matlab
state.t              % Current simulation time [h]
state.step           % Integer step counter
state.fields.c       % [Ny x Nx] double — Oxygen concentration
state.fields.v       % [Ny x Nx] double — VEGF concentration
state.fields.sigma   % [Ny x Nx] double — Tumor solid compressive stress [Pa]
state.cells.pos      % [N_cells x 2] double — (x, y) coordinates [mm]
state.cells.state    % [N_cells x 1] uint8  — 1=Prolif, 2=Hypox, 3=Necrotic
state.cells.age      % [N_cells x 1] double — Cell-cycle timer [h]
state.cells.hyp_time % [N_cells x 1] double — Accumulated time below c_nec [h]
state.vessels.nodes  % Struct/Table: id, pos [x,y], pressure, is_parent, is_tip
state.vessels.edges  % Struct/Table: node_a, node_b, r0, r_eff, Q, zero_Q_time
```

---

## 4. Directory Structure & Single-Role File Manifest

```text
angiogenic-switch-engine/
├── CLAUDE.md
├── SPEC.md
├── CITATION.bib
├── docs/
│   └── PARAMETER_TABLE.md
├── config/
│   ├── default_params.m          # Pure baseline parameter constructor
│   └── sweep_grid_config.m       # Latin Hypercube / factorial sweep generator
├── src/
│   ├── pde/
│   │   ├── step_oxygen_pde.m     # Advances oxygen field c(x,t) with CFL check
│   │   └── step_vegf_pde.m       # Advances VEGF field v(x,t) with CFL check
│   ├── abm/
│   │   ├── init_tumor_spheroid.m # Initializes avascular cell cluster
│   │   ├── compute_solid_stress.m# Cell repulsion mechanics & grid stress projection
│   │   └── update_cell_states.m  # Phenotype transitions, division, necrosis clearance
│   ├── vasculature/
│   │   ├── init_host_vessels.m   # Initializes parent host vessels on domain flanks
│   │   ├── step_sprouting.m      # Tip initiation, chemotactic migration, branching
│   │   ├── resolve_anastomosis.m # Tip-to-vessel loop fusion detection
│   │   └── update_vessel_perfusion.m # Poiseuille flow solver, stress collapse & pruning
│   ├── engine/
│   │   ├── init_simulation_state.m   # Assembles initial state struct
│   │   └── run_single_simulation.m   # Master time-loop coupling PDE, ABM & vasculature
│   └── metrics/
│       ├── compute_growth_metrics.m      # Extracts R_eff(t), N_viable(t), hypoxic fraction, Q_tot
│       ├── classify_switch_regime.m      # Classifies Dormant vs. Aborted vs. Breakout
│       └── compute_dimensionless_groups.m# Computes Da_O2, Pi_VEGF, Pi_sigma
├── experiments/
│   ├── run_baseline_demo.m       # Single reproducible reference trajectory
│   ├── run_phase_sweep.m         # Parallel (`parfor`) batch sweep over parameter space
│   └── run_sensitivity_sobol.m   # Global variance-based sensitivity on switch time & radius
├── analysis/
│   ├── plot_spatial_snapshot.m   # Multi-panel spatial plot (cells, O2, VEGF, vessels)
│   ├── plot_phase_diagram.m      # 2D regime phase map + transition boundary contours
│   └── plot_scaling_collapse.m   # Dimensionless data collapse & growth exponent fits
├── tests/
│   ├── test_krogh_diffusion_limit.m # Verifies O2 diffusion-consumption against 1D slab and radial solutions
│   ├── test_poiseuille_network.m   # Verifies flow conservation & stress-induced collapse
│   ├── test_mass_conservation.m    # Checks PDE flux balance & non-negativity
│   └── test_seed_determinism.m     # Asserts identical outputs for identical seeds
└── results/                      # Git-ignored .mat outputs & exported figures
```

---

## 5. Observables, Dimensionless Groups & Regime Classification

### 5.1 Dimensionless Parameter Groups (`compute_dimensionless_groups.m`)
To test data collapse across parameter sweeps, every parameter set is mapped onto three core dimensionless numbers:
1. **Oxygen Damköhler Number ($\text{Da}_{O_2}$):** Ratio of maximum cellular oxygen consumption rate to diffusive oxygen transport across a characteristic $L_0 = 1\text{ mm}$ lesion scale:
   $$\text{Da}_{O_2} = \frac{k_{\text{uptake},c} \, \rho_{\max} \, L_0^2}{D_c \, c_{\text{blood}}}$$
2. **Angiogenic Recruitment Number ($\Pi_{\text{VEGF}}$):** expected sprouts per vessel node per cell cycle at the saturated hypoxic VEGF level, in the linear regime $v \ll K_v$ (*amended 2026-12-02, researcher decision*: the original form divided by $v_{\text{thresh}} = 0$):
   $$\Pi_{\text{VEGF}} = \frac{p_{\text{sprout}}}{K_v} \cdot \frac{k_{\text{sec},v}}{\lambda_v} \cdot T_{\text{cycle}}$$
   The parent-vessel gap $g$ enters the analysis as $\Pi_{\text{VEGF}}\, e^{-g/\ell_V}$, $\ell_V = \sqrt{D_v/\lambda_v}$ (docs/RESEARCH_PLAN.md 4.2). With $c$ normalised ($c_{\text{blood}} = 1$, $\rho_{\max} = 1$), $\text{Da}_{O_2} = k_{\text{uptake},c} L_0^2 / D_c$.
3. **Mechano-Vascular Compliance Ratio ($\Pi_{\sigma}$):** Ratio of characteristic tumor solid compressive stress to vessel collapse threshold:
   $$\Pi_{\sigma} = \frac{\sigma_{\text{arrest}}}{\sigma_{\text{collapse}}}$$

### 5.2 Quantitative Regime Classifier (`classify_switch_regime.m`)
Each trajectory of duration $T_{\text{end}}$ (e.g., $T_{\text{end}} = 1200\text{ h} \approx 50\text{ days}$) is assigned one of three mutually exclusive regime labels:
* **Regime 1 (`DORMANT_PLATEAU`):** Total perfused neo-vessel length $L_{\text{perf}}(T_{\text{end}}) \approx 0$ AND final effective radius $R_{\text{eff}}(T_{\text{end}}) < 1.3\text{ mm}$ with late-time growth rate $\frac{dR_{\text{eff}}}{dt} < 0.2\ \mu\text{m/h}$.
* **Regime 2 (`ABORTED_OSCILLATORY`):** Sprouting occurred ($\max_t L_{\text{sprout}}(t) > 0.5\text{ mm}$), but sustained perfusion failed to establish or collapsed under solid stress, keeping $R_{\text{eff}}(T_{\text{end}}) < 1.5\text{ mm}$ or exhibiting cyclic sprout-and-prune oscillations.
* **Regime 3 (`VASCULAR_BREAKOUT`):** Functional anastomosed neo-vessels perfuse the tumor core ($Q_{\text{neo}}(T_{\text{end}}) > Q_{\text{crit}}$), relieving core hypoxia and driving sustained expansion past $R_{\text{eff}} > 1.5\text{ mm}$.
* *Amended 2026-12-02 (researcher decision, docs/RESEARCH_PLAN.md 4.4):* the implemented classifier uses cell counts, not the hole-filled $R_{\text{eff}}$. With $N_{\text{ref}}$ the cell count at `params.regime.t_ref_h`: restart = first time $N > 1.5 N_{\text{ref}}$ (D12); crash = a run of samples each losing > 10 % of cells (D13). `DORMANT_PLATEAU`: no perfused sprout and no restart. `AVASCULAR_RESTART` (added): restart without perfused sprouts, the boundary instability. `VASCULAR_BREAKOUT`: perfused sprouts, restart, $N > 2 N_{\text{ref}}$ at the end and fewer than 2 crashes. Otherwise `ABORTED_OSCILLATORY`.

---

## 6. Verification & Phased Implementation Roadmap

### Phase 1: Foundation, Citations & PDE/ABM Avascular Baseline
1. Create `CITATION.bib`, `docs/PARAMETER_TABLE.md`, and `config/default_params.m`.
2. Implement `src/pde/step_oxygen_pde.m` and `src/abm/` modules (`init_tumor_spheroid.m`, `compute_solid_stress.m`, `update_cell_states.m`).
3. **Gate 1 Verification (`tests/science/test_krogh_diffusion_limit.m`):** With angiogenesis disabled ($p_{\text{sprout}} = 0$), confirm that an initially growing spheroid reaches a **dormant window**: diameter **1.0–2.0 mm** with $|dR_{\text{eff}}/dt| < 0.2\ \mu$m/h held for **≥ 200 h** (`src/metrics/compute_dormant_window.m`, thresholds in `params.gate`), with a necrotic core and a viable rim throughout, matching analytical reaction–diffusion theory.
   *Amended 2026-11-30 (researcher decision):* the original wording ("arrests at a stable steady state") was replaced. Runs K–O showed that in every model version the tumor edge later develops a physical long-wavelength growth instability (grid-independent, see `docs/EXPERIMENT_LOG.md`). Surface tension delays it but does not remove it. Dormancy duration and the onset time and mode of the instability are reported as observables for the phase diagram.
   *Amended 2026-12-03 (researcher decision):* the full simulation was removed from this test, which keeps only the analytical O2 checks. The final-model baseline has no dormant window (runs 47–51, `docs/EXPERIMENT_LOG.md`); whether co-option alone removes it is tested by ablation A3 (runs 69–71), an experiment rather than a verification check.

### Phase 2: Dynamic Vascular Network & Mechano-Perfusion Coupling
1. Implement `src/pde/step_vegf_pde.m` and `src/vasculature/` modules (`init_host_vessels.m`, `step_sprouting.m`, `resolve_anastomosis.m`, `update_vessel_perfusion.m`).
2. **Gate 2 Verification (`tests/test_poiseuille_network.m` & `tests/test_seed_determinism.m`):** Verify Kirchhoff flow conservation at every junction, verify vessel collapse when $\sigma > \sigma_{\text{collapse}}$, and confirm bitwise reproducibility across identical seeds.

### Phase 3: Metrics, Phase-Space Sweeps & Scaling Analysis
1. Implement `src/metrics/` (`compute_growth_metrics.m`, `classify_switch_regime.m`, `compute_dimensionless_groups.m`).
2. Implement `experiments/run_phase_sweep.m` (using MATLAB `parfor` across a 2D/3D grid of $\text{Da}_{O_2}$, $\Pi_{\text{VEGF}}$, and $\Pi_{\sigma}$ with multiple RNG replicates per point).
3. Implement `analysis/plot_phase_diagram.m` and `analysis/plot_scaling_collapse.m` to generate publication-ready phase maps and pre-/post-switch growth exponent comparisons.

---

## 7. Foundational Literature References (Seed for `CITATION.bib`)
* **`[Folkman1971]`** Folkman, J. (1971). *Tumor angiogenesis: therapeutic implications.* New England Journal of Medicine, 285(21), 1182–1186. (Original observation of the ~1–2 mm avascular diffusion limit and angiogenic switch).
* **`[Anderson1998]`** Anderson, A. R. A., & Chaplain, M. A. J. (1998). *Continuous and discrete mathematical models of tumor-induced angiogenesis.* Bulletin of Mathematical Biology, 60(5), 857–899. (Chemotactic tip-cell migration, branching, and anastomosis rules).
* **`[Owen2009]`** Owen, M. R., Alarcón, T., Maini, P. K., & Byrne, H. M. (2009). *Angiogenesis and vascular remodelling in normal and cancerous tissues.* Journal of Mathematical Biology, 58(4–5), 689–721. (Hybrid PDE–ABM vascular remodeling, Poiseuille perfusion, and pruning).
* **`[Drasdo2005]`** Drasdo, D., & Höhme, S. (2005). *A single-cell-based model of tumor growth in vitro: monolayers and spheroids.* Physical Biology, 2(3), 133–147. (Center-based cell mechanics, contact inhibition, and diffusion-limited spheroid plateau).
* **`[Stylianopoulos2012]`** Stylianopoulos, T., et al. (2012). *Causes, consequences, and remedies for growth-induced solid stress in murine and human tumors.* PNAS, 109(38), 15101–15108. (Compressive solid stress collapsing tumor blood vessels).
* **`[Grote1977]`** Grote, J., Süsskind, R., & Vaupel, P. (1977). *Oxygen diffusivity in tumor tissue (DS-carcinosarcoma) under temperature conditions within the range of 20–40°C.* Pflügers Archiv, 372(1), 37–42. (Tissue oxygen diffusion coefficient).