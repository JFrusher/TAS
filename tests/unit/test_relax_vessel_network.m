%% ========================================================================
% FILE:         tests/unit/test_relax_vessel_network.m
% ROLE:         Unit test: the collapse-flow-adaptation loop converges, returns flows solved on the final radii,
%               collapses a stressed segment, and errors when the iteration cap is hit.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Owen2009] Sect. 2.1, App. A.3 (iterate flow and radii until max |dR/R| < R_reltol)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/engine/relax_vessel_network.m, tests/helpers/{make_vessel_graph, small_test_params}.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   src/vasculature/{apply_stress_collapse, solve_vessel_flow, compute_wall_shear_stress, adapt_vessel_radii}.m
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
p = small_test_params(); q = p.vasc; mmHg = 133.322;
Z = zeros(p.domain.Ny, p.domain.Nx);
% a straight vessel 1-2-3 with fixed end pressures, plus a side branch 2-4-3 (a loop)
v = make_vessel_graph([0.1 0.1; 0.1 0.5; 0.1 0.9; 0.3 0.5], [1 2; 2 3; 2 4; 4 3], [0.01; 0.01; 0.004; 0.004]);
bc = [1; 3]; bp = [25; 15] * mmHg;
w = relax_vessel_network(v, Z, bc, bp, p);
[~, rel] = adapt_vessel_radii(w, compute_wall_shear_stress(w), p);
assert(rel < q.R_reltol);                                              % converged: one more step changes nothing
assert(abs(w.edges.Q(1) - w.edges.Q(2) - w.edges.Q(3)) < 1e-12 * abs(w.edges.Q(1)));   % mass balance at node 2 on the final radii
assert(isequal(w.edges.r_eff, w.edges.r0) && ~isequal(w.edges.r0, v.edges.r0));       % no stress: r_eff = adapted r0
S = Z; mid = [0.2 0.7];                                                % stress the midpoint pixel of edge 4 above sigma_collapse
S(floor(mid(2) / p.domain.dy) + 1, floor(mid(1) / p.domain.dx) + 1) = 2 * q.sigma_collapse;
w = relax_vessel_network(v, S, bc, bp, p);
assert(w.edges.r_eff(4) == 0 && w.edges.Q(4) == 0 && abs(w.edges.Q(3)) < q.Q_perfused && w.edges.r0(3) == 0.004);   % branch closed: dead end, round-off flow only, not adapted
p.vasc.adapt_max_iter = 1;
try, relax_vessel_network(v, Z, bc, bp, p); error('no error'); catch e, assert(strcmp(e.identifier, 'relax_vessel_network:converge')); end
