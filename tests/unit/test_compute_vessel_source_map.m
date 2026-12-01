%% ========================================================================
% FILE:         tests/unit/test_compute_vessel_source_map.m
% ROLE:         Unit-test every branch and edge case of src/vasculature/compute_vessel_source_map.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/compute_vessel_source_map.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

p = small_test_params();

%% Parent nodes mark exactly their grid columns
m = compute_vessel_source_map(init_host_vessels(p), p);
cols = floor(p.vasc.x_parent / p.domain.dx) + 1;
assert(isequal(find(any(m, 1)), cols) && all(all(m(:, cols) == 1)) && nnz(m) == 2 * p.domain.Ny);

%% Non-parent nodes are ignored in Phase 1
v = init_host_vessels(p); v.nodes.is_parent(:) = false;
assert(nnz(compute_vessel_source_map(v, p)) == 0);

% perfused new vessels supply; blind sprouts and round-off flow do not
v = init_host_vessels(p);
[v, a] = add_vessel_segment(v, 10, v.nodes.pos(10, :) + [0.1 0], 0.004);
v.edges.Q(:) = 0; v.edges.Q(end) = 1e-19;                % blind sprout: round-off only
assert(nnz(compute_vessel_source_map(v, p)) == 2 * p.domain.Ny);
v.edges.Q(end) = 1e-5;                                   % now carrying flow
m = compute_vessel_source_map(v, p);
assert(nnz(m) == 2 * p.domain.Ny + 1 && m(floor(v.nodes.pos(a, 2) / p.domain.dy) + 1, floor(v.nodes.pos(a, 1) / p.domain.dx) + 1) == 1);
