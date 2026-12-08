%% ========================================================================
% FILE:         tests/unit/test_add_vessel_segment.m
% ROLE:         Unit test: appending vessel segments keeps the graph contract consistent.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/add_vessel_segment.m, src/vasculature/init_host_vessels.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
p = small_test_params();
v0 = init_host_vessels(p); n0 = numel(v0.nodes.id); e0 = numel(v0.edges.node_a);
assert(all(v0.edges.age == 0) && all(v0.edges.stress_load == 0));        % SPEC 2.4 fields present
[v, a] = add_vessel_segment(v0, 5, [0.2 0.3], 0.005);                    % sprout from a parent node
[v, b] = add_vessel_segment(v, a, [0.25 0.3], 0.005);                    % tip extends
assert(a == n0 + 1 && b == n0 + 2 && numel(v.edges.node_a) == e0 + 2);
assert(v.nodes.base(a) == 5 && v.nodes.base(b) == 5);                 % sprout base propagates
assert(~v.nodes.is_tip(a) && v.nodes.is_tip(b) && ~v.nodes.is_parent(b) && isnan(v.nodes.pressure(b)));
assert(isequal([v.edges.node_a(end - 1:end), v.edges.node_b(end - 1:end)], [5 a; a b]));
assert(isequal(v.nodes.pos(b, :), [0.25 0.3]) && v.edges.r_eff(end) == 0.005 && isnan(v.edges.Q(end)));
f = fieldnames(v.edges);
assert(all(cellfun(@(k) numel(v.edges.(k)) == e0 + 2, f)));              % every edge field grew together
f = fieldnames(v.nodes);
assert(all(cellfun(@(k) size(v.nodes.(k), 1) == n0 + 2, f)));
for bad = [0, n0 + 3, 1.5]
    try, add_vessel_segment(v0, bad, [0 0], 0.005); error('no error'); catch e, assert(strcmp(e.identifier, 'add_vessel_segment:node')); end
end
