%% ========================================================================
% FILE:         tests/science/test_vessel_collapse.m
% ROLE:         Gate 2 science check: a segment compressed above sigma_collapse closes, its flow diverts to the parallel path, and flow stays conserved.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Jain2014] / [Stylianopoulos2012] — solid stress collapses tumour vessels (SPEC 2.4 rule)
%   - [Owen2009] Eq. (18) — Poiseuille segments
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/apply_stress_collapse.m, src/vasculature/solve_vessel_flow.m, tests/helpers/make_vessel_graph.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
%
% PARAMETERS & UNITS:
%   - Two parallel 0.2 mm paths of radius 8 um between 25 and 15 mmHg; stress on one path's midpoint pixel from 0 to 1.5 sigma_collapse.
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
p = small_test_params(); d = p.domain; sc = p.vasc.sigma_collapse; mmHg = 133.322;
v0 = make_vessel_graph([0.2 0.2; 0.4 0.2; 0.2 0.6; 0.4 0.6; 0.2 0.4; 0.4 0.4], [1 2; 3 4; 5 1; 5 3; 2 6; 4 6], 8e-3 * ones(6, 1));
mid = sub2ind([d.Ny, d.Nx], floor(0.6 / d.dy) + 1, floor(0.3 / d.dx) + 1);   % midpoint pixel of path 2 (edge 2)
f = [0 0.25 0.5 0.75 0.99 1 1.5]; Q = zeros(numel(f), 2); res = 0;
for k = 1:numel(f)
    S = zeros(d.Ny, d.Nx); S(mid) = f(k) * sc;
    v = solve_vessel_flow(apply_stress_collapse(v0, S, p), [5 6], [25 15] * mmHg, p);
    Q(k, :) = v.edges.Q(1:2)';
    net = accumarray(v.edges.node_a, -v.edges.Q, [6 1]) + accumarray(v.edges.node_b, v.edges.Q, [6 1]);
    res = max(res, max(abs(net(1:4))) / max(abs(v.edges.Q)));
end
fprintf('Vessel collapse: flow in compressed path / open path at sigma/sigma_c = %s; Kirchhoff residual %.1e\n', ...
        sprintf('%g:%.3f ', [f; Q(:, 2)' ./ Q(:, 1)']), res);
assert(abs(Q(1, 2) / Q(1, 1) - 1) < 1e-12);               % unloaded: symmetric
assert(all(diff(Q(:, 2)) <= 0));                          % more stress, less flow
assert(all(Q(f >= 1, 2) == 0) && all(Q(f >= 1, 1) > 0));   % at and above sigma_collapse: closed; all flow through path 1
assert(res < 1e-10);                                       % conservation at every junction throughout
