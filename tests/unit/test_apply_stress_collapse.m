%% ========================================================================
% FILE:         tests/unit/test_apply_stress_collapse.m
% ROLE:         Unit test: radius shrinks linearly with stress, closes at sigma_collapse, snaps to 0 below r_min.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Jain2014] SPEC 2.4 rule r_eff = r0 max(0, 1 - sigma/sigma_collapse)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/apply_stress_collapse.m, tests/helpers/make_vessel_graph.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
p = small_test_params(); d = p.domain; sc = p.vasc.sigma_collapse;
% four segments, each with its midpoint in a different pixel
v = make_vessel_graph([0.11 0.11; 0.15 0.11; 0.31 0.31; 0.35 0.31; 0.51 0.51; 0.55 0.51; 0.71 0.71; 0.75 0.71], [1 2; 3 4; 5 6; 7 8], 0.01 * ones(4, 1));
S = zeros(d.Ny, d.Nx);
px = @(x, y) sub2ind([d.Ny, d.Nx], floor(y / d.dy) + 1, floor(x / d.dx) + 1);
S(px(0.33, 0.31)) = sc / 2;                               % half-way: r0 / 2
S(px(0.53, 0.51)) = 2 * sc;                               % above sigma_collapse: closed
S(px(0.73, 0.71)) = sc * (1 - 0.5 * p.vasc.r_min / 0.01); % leaves r0/2 * r_min/r0 = r_min/2 < r_min: snaps to 0
v = apply_stress_collapse(v, S, p);
assert(v.edges.r_eff(1) == 0.01 && abs(v.edges.r_eff(2) - 0.005) < 1e-15 && v.edges.r_eff(3) == 0 && v.edges.r_eff(4) == 0);
assert(isequal(v.edges.stress_load, [0; sc / 2; 2 * sc; S(px(0.73, 0.71))]));
assert(isequal(v.edges.r0, 0.01 * ones(4, 1)));           % reversible: r0 untouched
v = apply_stress_collapse(v, zeros(d.Ny, d.Nx), p);
assert(all(v.edges.r_eff == 0.01));                        % decompression reopens
try, apply_stress_collapse(v, zeros(3), p); error('no error'); catch e, assert(strcmp(e.identifier, 'apply_stress_collapse:size')); end
