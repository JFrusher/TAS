function params = default_params()
%% ========================================================================
% FILE:         config/default_params.m
% ROLE:         Return the complete Phase 1 baseline parameter struct (no computation, no I/O).
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Grote1977] Grote, Suesskind, Vaupel (1977). Pflugers Arch 372(1):37-42.
%                DOI: 10.1007/BF00582204 | Used for: D_c (tissue O2 diffusivity ~2e-9 m^2/s)
%   - [HockelVaupel2001] Hockel & Vaupel (2001). JNCI 93(4):266-276.
%                DOI: 10.1093/jnci/93.4.266 | Used for: hypoxia threshold ~10 mmHg -> c_hyp
%   - [Helmlinger1997] Helmlinger et al. (1997). Nat Biotechnol 15(8):778-783.
%                DOI: 10.1038/nbt0897-778 | Used for: sigma_arrest (45-120 mmHg growth inhibition)
%   - [Drasdo2005] Drasdo & Hoehme (2005). Phys Biol 2(3):133-147.
%                DOI: 10.1088/1478-3975/2/3/001 | Used for: form of repulsion/adhesion mechanics
%   - [MacGabhann2004] Mac Gabhann & Popel (2004). AJP Heart 286(1):H153-H164.
%                DOI: 10.1152/ajpheart.00254.2003 | Used for: D_v order of magnitude (value from SPEC.md)
%   - Values tagged [Assumed] are documented in docs/PARAMETER_TABLE.md.
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   None (root of the parameter graph)
%   - Downstream Callers:src/engine/init_simulation_state.m, src/engine/run_single_simulation.m, tests/*.m
%   - Coupled Modules:   every src/ module reads its subsystem sub-struct
%   - Verification Test: tests/science/test_krogh_diffusion_limit.m
%
% INPUTS:       none
% OUTPUTS:      params — struct with sub-structs domain, time, pde, abm, vasc, seed
% ASSUMPTIONS:  Model units are mm and h. Oxygen is normalized by vessel O2 (c_blood = 1),
%               so c = 0.25 ~ 10 mmHg if vessel pO2 ~ 40 mmHg. VEGF is normalized (dimensionless).
%
% PARAMETERS & UNITS:  see inline comments and docs/PARAMETER_TABLE.md
% ========================================================================

% --- domain ------------------------------------------------------------------
params.domain.Lx = 8.0;                 % domain width [mm]; SPEC 2.1 had 6 mm, enlarged 2026-12-02 (run 43 reached the edge at 1061 h)
params.domain.Ly = 8.0;                 % domain height [mm]
params.domain.dx = 0.02;                % grid spacing [mm] (20 um)
params.domain.dy = 0.02;                % grid spacing [mm] (must equal dx)
params.domain.Nx = round(params.domain.Lx / params.domain.dx);   % [-] 400
params.domain.Ny = round(params.domain.Ly / params.domain.dy);   % [-] 400

% --- time --------------------------------------------------------------------
params.time.t_end         = 1200;       % horizon [h] (~50 days, SPEC 5.2)
params.time.dt_bio        = 0.5;        % ABM / vascular step [h] (SPEC 2.1)
params.time.dt_pde        = 0.5;        % VEGF backward-Euler step [h]; = dt_bio (implicit, no CFL limit)
params.time.save_interval = 12;         % history sampling interval [h]
params.time.snapshot_interval = 48;     % spatial snapshot interval for recorded runs [h]

% --- continuum (oxygen, VEGF) --------------------------------------------------
params.pde.D_c           = 2.0e-9 * 1e6 * 3600;  % O2 diffusivity [mm^2/h] = 7.2 [Grote1977]
params.pde.c_blood       = 1.0;         % vessel O2, normalization [-]
params.pde.P_c           = 1.0e4;       % parent-vessel O2 transfer coeff P*S/V [1/h] [Assumed]
params.pde.P_host        = 500;         % host capillary-bed O2 supply coeff [1/h] [Assumed]
params.pde.k_reg         = 1 / 168;     % host capillary-bed regression rate under the tumour [1/h] (1/7 d) [Assumed — Phase Sweep Range; [Holash1999] qualitative]; Inf = immediate
params.pde.lambda_c_host = 100;         % host tissue O2 consumption [1/h] [Assumed]
params.pde.k_uptake_c    = 800;         % viable tumor O2 uptake at full packing [1/h] [Assumed]
params.pde.D_v           = 1.0e-11 * 1e6 * 3600; % VEGF diffusivity [mm^2/h] = 0.036 [MacGabhann2004]
params.pde.k_sec_v       = 1.0;         % max hypoxic VEGF secretion [1/h] (normalized v) [Assumed]
params.pde.k_uptake_v    = 1.0;         % endothelial VEGF uptake [1/h] [Assumed]
params.pde.lambda_v      = log(2) / 1.0;% VEGF decay, 1 h half-life [1/h] [Assumed]
params.pde.gamma_tension = 3e-5;        % tissue surface tension x mobility in P = gamma*kappa [mm^3/h] [Assumed — Phase Sweep Range]; stable below 3.7e-4
params.pde.curv_smooth   = 0.06;        % Gaussian smoothing length for boundary curvature [mm] (3 dx: noise +-9 %, l=5 kept 68 %) [Assumed]

% --- tumor cells ---------------------------------------------------------------
params.abm.R0           = 0.15;         % initial spheroid radius [mm] (SPEC 2.3)
params.abm.r_cell       = 0.01;         % cell radius [mm] (20 um diameter) [Assumed]
params.abm.T_cycle      = 24;           % cell-cycle duration [h] [Assumed]
params.abm.c_hyp        = 0.25;         % hypoxic threshold [-] (~10 mmHg) [HockelVaupel2001]
params.abm.c_nec        = 0.05;         % necrotic threshold [-] (~2 mmHg) [Assumed]
params.abm.T_nec        = 6;            % anoxia duration before necrosis [h] [Assumed]
params.abm.k_lys        = 0.03;         % necrotic area dissolution rate [1/h] [Assumed — calibrated]
params.abm.r_min_frac   = 0.3;          % necrotic cell removed below this radius fraction [-] [Assumed]
params.abm.tau_void     = 1 / params.abm.k_lys; % enclosed-void closing time = necrotic dissolution time, ~33 h [h] [Assumed — Phase Sweep Range]
params.abm.k_repulsion  = 0.25;         % overlap relaxed per mechanics iteration (mu*k*dt) [-] [Drasdo2005 form, Assumed value]
params.abm.beta_adh     = 0.2;          % adhesion / repulsion stiffness ratio [-] [Drasdo2005 form, Assumed value]
params.abm.eps_adh      = 0.1;          % adhesion range as fraction of contact distance [-] [Assumed]
params.abm.n_mech_iter  = 10;           % mechanics relaxation iterations per dt_bio [-] [Assumed]
params.abm.E_cell       = 1.0e3;        % cell elastic modulus for stress readout [Pa] [Assumed]
params.abm.sigma_arrest = 6.0e3;        % compressive stress for proliferation arrest [Pa] [Helmlinger1997]
params.abm.k_apo        = 0.1 * log(2) / params.abm.T_cycle; % apoptosis rate of viable cells [1/h] (2.9e-3) [Assumed — Phase Sweep Range; [Holmgren1995] qualitative]; 0 = off
params.abm.K_cyc        = params.abm.c_hyp; % O2 half-saturation of cell-cycle speed [-] [Assumed — Phase Sweep Range]; 0 = fixed T_cycle

% --- vasculature (Phase 1: parent vessels only) ------------------------------
params.vasc.x_parent  = [3.0, 5.0];     % parent host vessel x-positions [mm]: 1 mm either side of the centre (gap to the plateau edge ~0.45 mm = 2 VEGF decay lengths); was [2, 4] in the 6 mm domain, SPEC 2.3 had 0.8/5.2
params.vasc.r0_vessel = 0.01;           % parent vessel radius [mm] [Assumed]
params.vasc.p_sprout  = 0;              % maximum sprouting rate per vessel node [1/h]; 0 = angiogenesis off (Gate 1); Phase 2 runs: 0.02 (0.333e-3 /min) [Owen2009] Table 4
params.vasc.l_node_ref = 0.02;          % parent-vessel length per node that p_sprout refers to [mm] (20 um, the default dy): parent nodes weigh dy/l_node_ref, so dx refinement keeps the rate per mm (researcher decision 2026-12-08)
params.vasc.K_v       = 1e-2;           % VEGF half-saturation for sprouting [-] [Assumed — Phase Sweep Range]; during dormancy v << K_v, so only p_sprout/K_v matters: a Phase 3 phase-diagram axis (researcher decision 2026-12-01)
params.vasc.v_thresh  = 0;              % VEGF threshold below which no sprout starts [-] (SPEC 2.4) [Assumed — 0: the saturating form of [Owen2009] Eq. (7) needs no threshold]
params.vasc.d_notch   = 0.2;            % Delta-Notch exclusion radius around a sprout [mm] [Owen2009] R_ex = 5 sites x 40 um
params.vasc.r_sprout  = 4e-3;           % radius of a new sprout [mm] (4 um) [Assumed — capillary scale]
params.vasc.D_tip     = 3.2e-3;         % tip random motility [mm^2/h] (53.3 um^2/min) [Owen2009] Table 4
params.vasc.chi_tip   = 0.256;          % chemotactic coefficient [mm^2/h per unit v] [Assumed — Phase Sweep Range]: scale D_tip x gamma from [Owen2009] Table 4 (gamma = 8e4 um per Owen VEGF unit; units do not transfer)
params.vasc.r_anast   = 0.02;           % anastomosis capture radius [mm] (half of Owen's 40 um lattice site) [Owen2009]
params.vasc.T_branch  = 18;             % branching age psi: a sprout branches only once older than this [h] (0.75 days) [Anderson1998] Sect. 4.2
params.vasc.k_branch  = 1 / 18;         % branching rate of a mature tip at saturating VEGF [1/h] [Assumed — Phase Sweep Range 0.01-0.2]: [Anderson1998] P_b is per unstated time step
params.vasc.P_in      = 25 * 133.322;   % inlet pressure (y = 0 end of each parent vessel) [Pa] (25 mmHg) [Owen2009] Table 3
params.vasc.P_out     = 15 * 133.322;   % outlet pressure (y = Ly end of each parent vessel) [Pa] (15 mmHg) [Owen2009] Table 3
params.vasc.o2_map    = 'perfused';     % vessel nodes that supply O2 (compute_vessel_source_map): 'perfused', radius-weighted [Owen2009] Eq. (5); 'perfused_unweighted' = weight 1 (ablation A5)
params.vasc.vegf_map  = 'all';          % vessel nodes that take up VEGF: 'all' endothelium, radius-weighted [Anderson1998]; 'perfused_unweighted' = perfused only, weight 1 (ablation A6)
params.vasc.Q_perfused = 1e-12;         % numerical floor for 'carries flow' [mm^3/s]: blind sprouts ~1e-19 (round-off), a capillary loop ~1e-5 (not a physical parameter)
params.vasc.H_in      = 0.45;           % inflow (discharge) haematocrit [-] [Owen2009] Table 3
params.vasc.mu_plasma = 1.2e-3;         % plasma viscosity [Pa s] (1.2 cP) [Assumed — Owen2009 Table 3 lists 1.2 with garbled units; to verify against Pries2001]
params.vasc.r_min     = 1e-3;           % smallest radius that carries flow [mm] (1 um) [Owen2009] Table 3 R_MIN
params.vasc.sigma_collapse = 3.3e3;     % stress at which a vessel closes [Pa] [Assumed — Phase Sweep Range 2-8 kPa]: luminal pressure 25 mmHg [Owen2009]; tumour stresses 0.37-8 kPa [Stylianopoulos2012]
params.vasc.wss_crit  = 0.833;          % wall shear stress below which the pruning timer runs [Pa] (8.33 dyn/cm^2) [Owen2009] Table 3
params.vasc.T_prune   = 4000 / 60;      % time a segment survives with low flow or collapsed [h] (4000 min) [Owen2009] Table 3
% Radius adaptation: used only by src/engine/relax_vessel_network.m and its tests; NOT called by the time step
% (researcher decision 2026-12-02: tested, does not change the boom-bust; docs/PHASE2_PLAN.md 2.11b)
params.vasc.k_s       = 1.15;           % radius adaptation: shrinking tendency [-] [Owen2009] Table 3, Eq. (1)
params.vasc.k_p       = 1.0;            % radius adaptation: pressure sensitivity [-] [Owen2009] Table 3, Eq. (2)
params.vasc.k_m       = 5 / 3;          % radius adaptation: metabolic sensitivity k_m^0 [-] (1.6 recurring) [Owen2009] Table 3, Eq. (3); k_m^V = 0
params.vasc.tau_ref   = 0;              % radius adaptation: shear-stress offset [dyn/cm^2] [Owen2009] Table 3
params.vasc.Q_ref     = 4e-5 * 1e3 / 60; % radius adaptation: reference flow [mm^3/s] (4e-5 cm^3/min) [Owen2009] Table 3
params.vasc.eps_adapt = 1e-2;           % radius adaptation pseudo-time step eps_t [-]: [Owen2009] Table 3 uses 1e-4; 1e-2 is a numerical choice (adaptation is quasi-steady, eps_t sets only the iteration count; equilibrium independence: tests/science/test_radius_adaptation.m)
params.vasc.R_reltol  = 1e-4;           % adaptation converged when max |dR/R| per iteration is below this [-] [Owen2009] Table 3; with eps_t 1e-2 this is |S_tot| < 0.01 (0.8 % radius error, test_radius_adaptation)
params.vasc.r_max     = 0.05;           % largest vessel radius [mm] (50 um) [Owen2009] Table 3 R_MAX
params.vasc.adapt_max_iter = 2e5;       % cap on adaptation iterations per vascular step [-] [Assumed — numerical guard, error if hit]

% --- Gate 1 (avascular dormancy) criteria — SPEC section 6, redefined 2026-11-30 ----
params.gate.D_band_mm         = [1 2];  % dormant diameter band [mm] [Folkman1971]
params.gate.dRdt_max_um_per_h = 0.2;    % dormancy growth-rate limit [um/h] (SPEC 5.2)
params.gate.min_dormant_h     = 200;    % minimum dormant window [h] (researcher decision)
params.gate.slope_halfwidth_h = 24;     % half-width of the local dR/dt fit [h]

% --- observables -----------------------------------------------------------------
params.metrics.envelope_radius = 0.2;   % closing radius defining the tumour envelope for open-cavity area [mm] [Assumed — measurement scale, decision 2.0d]
params.metrics.L0 = 1.0;                % characteristic lesion scale for Da_O2 [mm] (SPEC 5.1) [Folkman1971]

% --- regime classifier (RESEARCH_PLAN 4.4); frozen from the baseline runs before Map A -------------
params.regime.t_ref_h         = 408;    % reference time for the cell count N_ref [h]: mean core onset (first N_anoxic > 50) of the 8 mm avascular baseline, runs 47-51 (researcher decision 2026-12-03)
params.regime.restart_factor  = 1.5;    % restart = first time cells exceed this x N_ref [-] (researcher decision D12)
params.regime.breakout_factor = 2.0;    % breakout = cells stay above this x N_ref to the end [-] (RESEARCH_PLAN 4.4)
params.regime.crash_frac      = 0.1;    % crash = consecutive samples each losing more than this fraction of cells [-] (D13)
params.regime.min_crashes     = 2;      % aborted switch if at least this many crashes [-] (RESEARCH_PLAN 4.4)

% --- reproducibility -------------------------------------------------------------
params.seed = uint32(1);                % RNG seed for rng(seed, 'twister')
end
