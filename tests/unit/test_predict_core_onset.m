%% ========================================================================
% FILE:         tests/unit/test_predict_core_onset.m
% ROLE:         Unit-test every branch of analysis/predict_core_onset.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see docs/COOPTION_DORMANCY.md Eqs. 1-3)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/predict_core_onset.m, config/default_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(root, 'analysis'), fullfile(root, 'config'));
p = default_params();

%% At h* the local balance (Eq. 1) gives exactly c_nec
[t, h] = predict_core_onset(p, 1.2);
q = p.pde; c = q.P_host * h / (q.k_uptake_c * 1.2 + (q.P_host + q.lambda_c_host) * h);
assert(abs(c - p.abm.c_nec) < 1e-12, 'balance at h* is %g, not c_nec', c);
assert(abs(exp(-q.k_reg * t) - h) < 1e-12);

%% Denser viable tissue raises h* and so brings the core forward; faster regression too
assert(predict_core_onset(p, 1.5) < t);
p2 = p; p2.pde.k_reg = 1 / 72; assert(abs(predict_core_onset(p2, 1.2) - t * 72 / 168) < 1e-9);

%% k_reg = Inf: no delay from the bed
p3 = p; p3.pde.k_reg = Inf; assert(predict_core_onset(p3, 1.2) == 0);

%% Errors: nonpositive phi; bed too weak to keep anyone alive
try, predict_core_onset(p, 0); error('no error'); catch e, assert(strcmp(e.identifier, 'predict_core_onset:phi')); end
p4 = p; p4.pde.P_host = 1;
try, predict_core_onset(p4, 1.2); error('no error'); catch e, assert(strcmp(e.identifier, 'predict_core_onset:noBed')); end
fprintf('predict_core_onset: balance, ordering, k_reg = Inf and both errors pass\n');
