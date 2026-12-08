%% ========================================================================
% FILE:         tests/unit/test_compute_wall_shear_stress.m
% ROLE:         Unit test: WSS from pressures equals the Poiseuille form 4 mu Q / (pi r^3); closed and unperfused segments.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — Poiseuille identity r dP / (2L) = 4 mu Q / (pi r^3)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/compute_wall_shear_stress.m, src/vasculature/solve_vessel_flow.m, tests/helpers/make_vessel_graph.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
p = default_params();
v = make_vessel_graph([0 0; 0.1 0; 0.3 0; 0.5 0; 0.6 0], [1 2; 2 3; 4 5; 2 4], [0.01; 0.005; 0.01; 0]);
v = solve_vessel_flow(v, [1 3], [3000 2000], p);
tau = compute_wall_shear_stress(v);
r = v.edges.r_eff(1:2);
mu = compute_blood_viscosity(r, p.vasc.H_in, p);
assert(max(abs(tau(1:2) ./ (4 * mu .* abs(v.edges.Q(1:2)) ./ (pi * r.^3)) - 1)) < 1e-10);   % Poiseuille identity
assert(isnan(tau(3)) && tau(4) == 0);                      % unperfused component; closed segment
