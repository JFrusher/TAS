%% ========================================================================
% FILE:         tests/unit/test_compute_blood_viscosity.m
% ROLE:         Unit test: limits of the in vivo viscosity law and its singularity guard.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Owen2009] Eqs. (19)-(21) — limits derived from the law itself
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/compute_blood_viscosity.m, config/default_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'));
p = default_params(); mu0 = p.vasc.mu_plasma;
r = [0.002; 0.005; 0.01; 0.05];                          % 4-100 um diameter [mm]
D = 2e3 * r;
assert(max(abs(compute_blood_viscosity(r, 0, p) / mu0 - (D ./ (D - 1.1)).^2)) < 1e-12);   % H = 0: plasma only
big = compute_blood_viscosity(0.5, 0.45, p) / mu0;      % 1 mm diameter, normal haematocrit
assert(abs(big / 3.2 - 1) < 0.01);                       % large-vessel limit 3.2
mu = compute_blood_viscosity(r, 0.45 * ones(4, 1), p);
assert(all(mu > (D ./ (D - 1.1)).^2 * mu0));             % red cells raise viscosity above plasma
assert(isequal(size(mu), [4 1]));
try, compute_blood_viscosity(0.5e-3, 0.45, p); error('no error'); catch e, assert(strcmp(e.identifier, 'compute_blood_viscosity:radius')); end
