%% ========================================================================
% FILE:         tests/unit/test_predict_edge_instability.m
% ROLE:         Unit-test analysis/predict_edge_instability.m: growth rates, dominant mode, onset time and critical gamma against hand values.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — pure unit test
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/predict_edge_instability.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'analysis'), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
R = 0.5; l = (2:13)'; a = 0.02 * l;                                   % drive linear in l
P = predict_edge_instability(a, R, 0, ones(12, 1), 1e-3 * ones(12, 1), 0.1, 100);
assert(isequal(P.l, l) && isequal(P.sigma, a) && P.l_star == 13);   % gamma = 0: the highest mode wins
assert(abs(P.t_onset - (100 + log(100) / 0.26)) < 1e-9);
g = 1e-3;
P = predict_edge_instability(a, R, g, ones(12, 1), 1e-3 * ones(12, 1), 0.1, 100);
s = a - g * l .* (l.^2 - 1) / R^3;
assert(max(abs(P.sigma - s)) < 1e-12);
[~, i] = max(s); assert(P.l_star == l(i));
ls = sqrt((0.02 * R^3 / g + 1) / 3);                                  % d sigma/dl = 0 for a = c*l
assert(abs(P.l_star - ls) < 1);
assert(abs(P.gamma_crit - 0.02 * R^3 / 3) < 1e-15);
P = predict_edge_instability(a, R, 1.01 * P.gamma_crit, ones(12, 1), 1e-3 * ones(12, 1), 0.1, 100);
assert(all(P.sigma < 0) && isinf(P.t_onset));                        % above gamma_crit nothing grows
P = predict_edge_instability(-a, R, 0, ones(12, 1), ones(12, 1), 0.1, 0);
assert(P.gamma_crit == 0 && isinf(P.t_onset));                       % no drive
P = predict_edge_instability(a, R, g, 0.5 * ones(12, 1), 1e-3 * ones(12, 1), 0.1, 100);
assert(max(abs(P.sigma - (a - 0.5 * g * l .* (l.^2 - 1) / R^3))) < 1e-12);   % delivered fraction f
