function g = compute_dimensionless_groups(params)
%% ========================================================================
% FILE:         src/metrics/compute_dimensionless_groups.m
% ROLE:         Map a parameter set onto the dimensionless groups used for data collapse (SPEC 5.1).
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Owen2009] Owen, M. R. et al. (2009). "Angiogenesis and vascular remodelling in normal and cancerous
%                tissues." J. Math. Biol., 58(4-5), 689-721. DOI: 10.1007/s00285-008-0213-z
%                | Used for: saturating sprouting rate p_sprout*v/(v + K_v), linear (v << K_v) in Pi_VEGF
%   - [Folkman1971] Folkman, J. (1971). "Tumor angiogenesis: therapeutic implications." N. Engl. J. Med.,
%                285(21), 1182-1186. DOI: 10.1056/NEJM197111182852108 | Used for: L0 = 1 mm lesion scale
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   config/default_params.m
%   - Downstream Callers:experiments/run_phase_sweep.m (planned), analysis/plot_scaling_collapse.m (planned)
%   - Coupled Modules:   src/metrics/classify_switch_regime.m
%   - Verification Test: tests/unit/test_compute_dimensionless_groups.m, tests/science/test_group_unit_invariance.m
%
% INPUTS:       params (pde, abm, vasc, metrics.L0)
% OUTPUTS:      g — struct of the groups and decay lengths below
% ASSUMPTIONS:  Linear sprouting regime v << K_v; c normalised to c_blood = 1 and phi_max = 1.
% PARAMETERS & UNITS:
%   - Da_O2 = k_uptake_c*L0^2/D_c [-]: O2 consumption over diffusion across L0 (c normalised, c_blood = 1, phi <= 1)
%   - Pi_VEGF = (p_sprout/K_v)*(k_sec_v/lambda_v)*T_cycle [-]: expected sprouts per vessel node per cell cycle
%     at the saturated hypoxic VEGF level k_sec_v/lambda_v, linear regime v << K_v (researcher decision
%     2026-12-02: based on p_sprout/K_v). The gap enters as exp(-g/ell_V) in the analysis (RESEARCH_PLAN 4.2).
%   - Pi_sigma = sigma_arrest/sigma_collapse [-]
%   - ell_O2 = sqrt(D_c/k_uptake_c), ell_V = sqrt(D_v/lambda_v) [mm]: O2 and VEGF decay lengths
% ========================================================================
p = params.pde; a = params.abm; v = params.vasc;
den = [p.D_c, p.k_uptake_c, p.lambda_v, v.K_v, v.sigma_collapse];
if any(den <= 0)
    error('compute_dimensionless_groups:nonpositive', 'D_c, k_uptake_c, lambda_v, K_v and sigma_collapse must be positive.');
end
g.Da_O2 = p.k_uptake_c * params.metrics.L0^2 / p.D_c;
g.Pi_VEGF = (v.p_sprout / v.K_v) * (p.k_sec_v / p.lambda_v) * a.T_cycle;   % Ref: [Owen2009] Eq. (7), v << K_v
g.Pi_sigma = a.sigma_arrest / v.sigma_collapse;
g.ell_O2 = sqrt(p.D_c / p.k_uptake_c);
g.ell_V = sqrt(p.D_v / p.lambda_v);
end
