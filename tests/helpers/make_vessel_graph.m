function v = make_vessel_graph(pos, edges, r)
%% ========================================================================
% FILE:         tests/helpers/make_vessel_graph.m
% ROLE:         Test fixture: build a vessel graph struct (SPEC 2.4 layout) from node positions, an edge list and radii.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — test fixture
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/init_host_vessels.m (field layout)
%   - Downstream Callers:tests/unit/test_solve_vessel_flow.m, tests/science/test_poiseuille_network.m
%   - Coupled Modules:   none
%   - Verification Test: (fixture)
%
% INPUTS:       pos [n x 2] mm; edges [m x 2] node ids; r [m x 1] radius [mm]
% OUTPUTS:      v — vessel graph with NaN pressures and flows
% ASSUMPTIONS:  No parent or tip flags are needed by the flow solver; all set false. Each node is its own base
%               (tests that need sprout bases set them).
% ========================================================================
n = size(pos, 1); m = size(edges, 1);
v.nodes = struct('id', (1:n)', 'pos', pos, 'pressure', nan(n, 1), 'is_parent', false(n, 1), 'is_tip', false(n, 1), 'base', (1:n)');
v.edges = struct('node_a', edges(:, 1), 'node_b', edges(:, 2), 'r0', r(:), 'r_eff', r(:), 'Q', nan(m, 1), ...
                 'zero_Q_time', zeros(m, 1), 'age', zeros(m, 1), 'stress_load', zeros(m, 1));
end
