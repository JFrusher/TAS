%% ========================================================================
% FILE:         tests/unit/test_predict_interior_oxygen.m
% ROLE:         Unit-test analysis/predict_interior_oxygen.m against the balance it solves and the box average.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (docs/COOPTION_DORMANCY.md Eq. 1)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/predict_interior_oxygen.m, config/default_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(root, 'analysis'), fullfile(root, 'config'));
p = default_params(); q = p.pde; dx = p.domain.dx;

%% Uniform fields: supply equals uptake at the predicted c
h = 0.4 * ones(30); phi = 1.2 * ones(30);
c = predict_interior_oxygen(phi, h, p, 0.1);
k = 15; supply = q.P_host * h(k, k) * (1 - c(k, k)); uptake = (q.k_uptake_c * phi(k, k) + q.lambda_c_host * h(k, k)) * c(k, k);
assert(abs(supply - uptake) < 1e-12 * supply, 'balance not solved');

%% No tumour: host tissue level P / (P + lambda); no bed: no O2
assert(abs(predict_interior_oxygen(zeros(5), ones(5), p, 0.1) - q.P_host / (q.P_host + q.lambda_c_host)) < 1e-12);
assert(all(all(predict_interior_oxygen(phi, zeros(30), p, 0.1) == 0)));

%% Uptake is box-averaged: one dense pixel spreads over (2w+1)^2 pixels
w = round(0.1 / dx); phi = zeros(31); phi(16, 16) = (2 * w + 1)^2;
c1 = predict_interior_oxygen(phi, ones(31), p, 0.1);
c0 = q.P_host / (q.k_uptake_c * 1 + q.P_host + q.lambda_c_host);
assert(abs(c1(16, 16) - c0) < 1e-12 && abs(c1(16 + w, 16 + w) - c0) < 1e-12, 'box average wrong inside');
assert(c1(16 + w + 1, 16) > c0, 'box average leaks beyond the half-width');
fprintf('predict_interior_oxygen: balance, limits and box average pass\n');
