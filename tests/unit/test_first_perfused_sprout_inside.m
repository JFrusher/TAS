%% ========================================================================
% FILE:         tests/unit/test_first_perfused_sprout_inside.m
% ROLE:         Unit-test analysis/first_perfused_sprout_inside.m: first entry time, count, and the no-entry case.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/first_perfused_sprout_inside.m, tests/helpers/small_test_params.m,
%                        tests/helpers/make_vessel_graph.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   src/abm/project_cells_to_grid.m, src/abm/compute_tumor_masks.m
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'analysis'), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
p = small_test_params(); d = p.domain; q = p.vasc.Q_perfused;
[X, Y] = meshgrid(((1:d.Nx) - 0.5) * d.dx, ((1:d.Ny) - 0.5) * d.dy);
in = hypot(X - 0.5, Y - 0.5) < 0.15;                                      % a tumour disc of radius 0.15 mm
n = nnz(in);
cells = struct('pos', [X(in), Y(in)], 'radius', p.abm.r_cell * ones(n, 1), 'state', ones(n, 1), 'sigma', zeros(n, 1));
v = make_vessel_graph([0.1 0.1; 0.1 0.9; 0.5 0.5; 0.9 0.9], [1 2; 1 3; 2 4], 0.01 * ones(3, 1));
v.nodes.is_parent(1:2) = true;
v.edges.Q = [10 * q; 0; 10 * q];                                         % sprout to the centre not yet perfused
s = struct('t', {0, 48, 96}, 'cells', cells, 'vessels', v);
s(3).vessels.edges.Q(2) = 2 * q;                                         % perfused from 96 h

%% First entry: the 96 h snapshot, one node
[t, k] = first_perfused_sprout_inside(s, p);
assert(t == 96 && k == 1, 'expected 96 h and 1 node, got %g h and %d', t, k);

%% No entry: Inf and 0 (the perfused node outside the tumour does not count)
[t, k] = first_perfused_sprout_inside(s(1:2), p);
assert(isinf(t) && k == 0, 'expected Inf and 0, got %g and %d', t, k);
fprintf('first_perfused_sprout_inside: first entry and no entry pass\n');
