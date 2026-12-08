%% ========================================================================
% FILE:         tests/unit/test_count_perfused_sprout_nodes_inside.m
% ROLE:         Unit-test analysis/count_perfused_sprout_nodes_inside.m: perfusion rule, parent exclusion, mask, duplicates.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/count_perfused_sprout_nodes_inside.m, tests/helpers/small_test_params.m,
%                        tests/helpers/make_vessel_graph.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(root, 'analysis'), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
p = small_test_params(); d = p.domain; q = p.vasc.Q_perfused;
mask = false(d.Ny, d.Nx); mask(21:30, 21:30) = true;                    % x, y in [0.4, 0.6) mm
% nodes: 1, 2 parents; 3 inside; 4 outside; 5 inside
v = make_vessel_graph([0.1 0.1; 0.1 0.9; 0.5 0.5; 0.9 0.9; 0.45 0.55], [1 2; 1 3; 2 4; 3 5], 0.01 * ones(4, 1));
v.nodes.is_parent(1:2) = true;

%% Only perfused segments count, in either direction; parents and outside nodes never do
v.edges.Q = [10 * q; 0; 10 * q; 0];
assert(count_perfused_sprout_nodes_inside(v, mask, p) == 0, 'unperfused inside or perfused outside counted');
v.edges.Q(2) = -2 * q;
assert(count_perfused_sprout_nodes_inside(v, mask, p) == 1, 'negative flow above threshold not counted');
v.edges.Q(2) = q;
assert(count_perfused_sprout_nodes_inside(v, mask, p) == 0, 'flow at the threshold counted');

%% A node on two perfused segments counts once; a second inside node adds one
v.edges.Q = [10 * q; 2 * q; 10 * q; 2 * q];
assert(count_perfused_sprout_nodes_inside(v, mask, p) == 2, 'node 3 double-counted or node 5 missed');

%% Parent nodes inside the mask are excluded
v.nodes.is_parent(3) = true;
assert(count_perfused_sprout_nodes_inside(v, mask, p) == 1, 'parent inside counted');
fprintf('count_perfused_sprout_nodes_inside: threshold, sign, parents, mask and duplicates pass\n');
