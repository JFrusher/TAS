function [t_star, h_star] = predict_core_onset(params, phi_v)
%% ========================================================================
% FILE:         analysis/predict_core_onset.m
% ROLE:         Predict when co-opted host bed under the tumour centre stops keeping cells above the necrosis threshold.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None for the result: derived in docs/COOPTION_DORMANCY.md Eqs. (1)-(3) from this model's own O2 equation
%     (src/pde/step_oxygen_pde.m) and bed decay (src/vasculature/update_host_bed.m). [Holash1999] is the qualitative basis
%     of co-option and regression, cited in config/default_params.m, not used for any number here.
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   config/default_params.m (pde.P_host, pde.k_uptake_c, pde.lambda_c_host, pde.k_reg, abm.c_nec)
%   - Downstream Callers:analysis/evidence_cooption_dormancy.m, analysis/evidence_baseline_boom_bust.m (h*)
%   - Coupled Modules:   src/pde/step_oxygen_pde.m, src/vasculature/update_host_bed.m
%   - Verification Test: tests/unit/test_predict_core_onset.m
%
% INPUTS:       params — model params; phi_v — viable cell area fraction averaged over ~ell_O2 [-] (> 0)
% OUTPUTS:      h_star [-] — bed level below which interior O2 < c_nec (Eq. 2); t_star [h] — time the bed under a
%               point covered at t = 0 takes to fall to h_star, ln(1/h_star)/k_reg (Eq. 3); 0 for k_reg = Inf
% ASSUMPTIONS:  Deep interior (distance to the edge >> ell_O2): diffusion negligible, so supply = uptake locally:
%               P h (1 - c) = (k phi_v + lambda h) c (Eq. 1), with c_blood = 1. Bed under cover decays as exp(-k_reg t).
%               With k_reg = Inf the onset is set by diffusion instead, which this formula does not cover.
% PARAMETERS & UNITS:
%   - P_host, k_uptake_c, lambda_c_host, k_reg [1/h]; c_nec [-] (fraction of c_blood)
% ========================================================================
q = params.pde; cn = params.abm.c_nec;
if ~(phi_v > 0)
    error('predict_core_onset:phi', 'phi_v must be positive, got %g.', phi_v);
end
den = q.P_host * (1 - cn) - cn * q.lambda_c_host;
h_star = cn * q.k_uptake_c * phi_v / den;                       % docs/COOPTION_DORMANCY.md Eq. (2)
if den <= 0 || h_star >= 1
    error('predict_core_onset:noBed', 'Even fresh bed (h = 1) leaves interior O2 below c_nec (h* = %g).', h_star);
end
t_star = log(1 / h_star) / q.k_reg;                              % Eq. (3): exp(-k_reg t*) = h*
end
