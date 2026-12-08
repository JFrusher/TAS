%% ========================================================================
% FILE:         tests/unit/test_init_host_vessels.m
% ROLE:         Unit-test every branch and edge case of src/vasculature/init_host_vessels.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/init_host_vessels.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

p = small_test_params();

%% Two vertical parent vessels, one node per grid row, chained edges
v = init_host_vessels(p);
Ny = p.domain.Ny;
assert(numel(v.nodes.id) == 2 * Ny && all(v.nodes.is_parent) && ~any(v.nodes.is_tip));
assert(isequal(unique(v.nodes.pos(:, 1))', p.vasc.x_parent));
assert(numel(v.edges.node_a) == 2 * (Ny - 1));
assert(all(abs(v.nodes.pos(v.edges.node_b, 2) - v.nodes.pos(v.edges.node_a, 2) - p.domain.dy) < 1e-12));
assert(isequal(v.nodes.base, v.nodes.id));
assert(all(v.edges.r_eff == p.vasc.r0_vessel) && all(isnan(v.edges.Q)) && all(isnan(v.nodes.pressure)));
