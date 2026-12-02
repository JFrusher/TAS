function P = predict_edge_instability(a, R, gamma, f, eps0, A_onset, t_core)
%% ========================================================================
% FILE:         analysis/predict_edge_instability.m
% ROLE:         Linear-stability prediction of the edge instability: mode growth rates, dominant mode, onset time, critical gamma.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Greenspan1976] Greenspan, H. P. (1976). "On the growth and stability of cell cultures and solid tumors."
%                J. Theor. Biol., 56(1), 229-242. DOI: 10.1016/S0022-5193(76)80054-9 | Used for: mode-by-mode
%                linear stability of a growing tumour boundary with surface tension
%   - None for the relaxation term itself: derived in docs/STABILITY_THEORY.md from this model's own boundary
%     condition P = gamma*kappa with Darcy flow V = −grad P (checked by tests/science/test_surface_tension_relaxation.m)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/fit_mode_growth.m (a, eps0 from gamma = 0 runs), history (R, t_core)
%   - Downstream Callers:researcher / report figure scripts (RQ2, docs/RESEARCH_PLAN.md 3.2)
%   - Coupled Modules:   src/abm/apply_tissue_flow.m (gamma_tension)
%   - Verification Test: tests/unit/test_predict_edge_instability.m
%
% INPUTS:       a [L x 1] drive of modes l = 2..L+1 [1/h]; R [mm]; gamma [mm^3/h]; f [L x 1] delivered fraction of the
%               ideal relaxation (1 = ideal; from the discrete curvature, see docs/STABILITY_THEORY.md); eps0 [L x 1]
%               initial amplitudes [-]; A_onset [-] onset amplitude (0.1); t_core [h] time the necrotic core forms
% OUTPUTS:      P.l [L x 1]; P.sigma [L x 1] = a − f*gamma*l(l^2−1)/R^3 [1/h]; P.l_star — mode with the
%               largest sigma; P.t_onset [h] = t_core + min over growing modes of ln(A_onset/eps0)/sigma (Inf if
%               none grows); P.gamma_crit [mm^3/h] = max over l with a > 0 of a R^3/(f l(l^2−1)) (0 if none):
%               every mode is stable for gamma > gamma_crit
% ASSUMPTIONS:  Linear regime (amplitudes << 1), R constant over the onset time (plateau).
% ========================================================================
L = numel(a); l = (2:L + 1)'; a = a(:); f = f(:); eps0 = eps0(:);
relax = f .* l .* (l.^2 - 1) / R^3;                          % Hele-Shaw relaxation per unit gamma (docs/STABILITY_THEORY.md Eq. 6)
P.l = l;
P.sigma = a - gamma * relax;
[~, i] = max(P.sigma); P.l_star = l(i);
grow = P.sigma > 0;
P.t_onset = Inf;
if any(grow)
    P.t_onset = t_core + min(log(A_onset ./ eps0(grow)) ./ P.sigma(grow));
end
P.gamma_crit = max([0; a(a > 0) ./ relax(a > 0)]);
end
