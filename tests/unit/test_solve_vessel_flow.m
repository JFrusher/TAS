%% ========================================================================
% FILE:         tests/unit/test_solve_vessel_flow.m
% ROLE:         Unit test: Poiseuille network solve — series, parallel, unperfused parts, closed segments, errors.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Owen2009] Eq. (18) — Q = pi R^4 dP / (8 mu L)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/solve_vessel_flow.m, src/vasculature/compute_blood_viscosity.m, tests/helpers/make_vessel_graph.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
p = default_params(); mu = @(r) compute_blood_viscosity(r, p.vasc.H_in, p);
% series: two segments of different radius, 1 -> 2 -> 3
v = make_vessel_graph([0 0; 0.1 0; 0.3 0], [1 2; 2 3], [0.01; 0.005]);
v = solve_vessel_flow(v, [1 3], [3000 2000], p);
Rs = 8 * mu(0.01) * 0.1 / (pi * 0.01^4) + 8 * mu(0.005) * 0.2 / (pi * 0.005^4);
assert(all(abs(v.edges.Q / (1000 / Rs) - 1) < 1e-10));  % same flow in both, = dP / sum of resistances
% parallel: two segments between the same boundary nodes
v = make_vessel_graph([0 0; 0.1 0; 0.1 0.1], [1 2; 1 3; 3 2], [0.01; 0.01; 0.01]);
v = solve_vessel_flow(v, [1 2], [3000 2000], p);
assert(abs(v.edges.Q(1) / v.edges.Q(2) - (hypot(0.1, 0.1) + 0.1) / 0.1) < 1e-10 && abs(v.edges.Q(2) - v.edges.Q(3)) < 1e-12 * v.edges.Q(1));
% unperfused component and a closed segment
v = make_vessel_graph([0 0; 0.1 0; 0.5 0; 0.6 0; 0.2 0], [1 2; 3 4; 2 5], [0.01; 0.01; 0]);
v = solve_vessel_flow(v, [1 2], [3000 2000], p);
assert(all(isnan(v.nodes.pressure([3 4 5]))) && all(v.edges.Q(2:3) == 0) && v.edges.Q(1) > 0);
% one boundary pressure only: no flow
v = make_vessel_graph([0 0; 0.1 0; 0.2 0], [1 2; 2 3], [0.01; 0.01]);
v = solve_vessel_flow(v, 1, 2500, p);
assert(all(abs(v.nodes.pressure - 2500) < 1e-9) && all(abs(v.edges.Q) < 1e-15));
% errors
for c = {{[], []}, {[1 3], 3000}, {[1 3], [3000 NaN]}, {[1 9], [3000 2000]}, {[1.5 3], [3000 2000]}}
    try, solve_vessel_flow(v, c{1}{1}, c{1}{2}, p); error('no error'); catch e, assert(any(strcmp(e.identifier, {'solve_vessel_flow:bc', 'solve_vessel_flow:bcNode'}))); end
end
v = make_vessel_graph([0 0; 0 0], [1 2], 0.01);
try, solve_vessel_flow(v, [1 2], [3000 2000], p); error('no error'); catch e, assert(strcmp(e.identifier, 'solve_vessel_flow:length')); end
