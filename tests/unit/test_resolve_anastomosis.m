%% ========================================================================
% FILE:         tests/unit/test_resolve_anastomosis.m
% ROLE:         Unit test: anastomosis — capture radius, predecessor excluded, no fusion near its own base, tip-tip fusion.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Owen2009] Sect. 2.2 anastomosis rule
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/resolve_anastomosis.m, tests/helpers/make_vessel_graph.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
p = default_params(); ra = p.vasc.r_anast;
% vessel 1-2; sprout 3-4 (base node 3, 0.29 mm away) with tip 4 near node 2 (not its predecessor)
v = make_vessel_graph([0 0; 0 0.5; 0.3 0.505; 0.01 0.505], [1 2; 3 4], [0.01; 0.004]); v.nodes.is_tip(4) = true; v.nodes.base(4) = 3;
w = resolve_anastomosis(v, p);
assert(numel(w.edges.node_a) == 3 && isequal([w.edges.node_a(3), w.edges.node_b(3)], [4 2]) && ~w.nodes.is_tip(4));
assert(w.edges.r_eff(3) == p.vasc.r_sprout && isnan(w.edges.Q(3)) && numel(w.nodes.id) == 4);
x = v; x.nodes.pos(3, :) = [0.1 0.505];                   % base only 0.09 mm away (< d_notch): no fusion yet
assert(isequaln(resolve_anastomosis(x, p), x));
v.nodes.pos(4, :) = [0.1 0.9];                            % far from everything
assert(isequaln(resolve_anastomosis(v, p), v));
u = make_vessel_graph([0 0; 0.5 0.5; 0.5 + 0.5 * ra 0.5], [1 2; 2 3], [0.01; 0.004]); u.nodes.is_tip(3) = true; u.nodes.base(3) = 1;
assert(isequaln(resolve_anastomosis(u, p), u));           % only its own predecessor is near: no fusion
t = make_vessel_graph([0 0; 0.3 0.3; 0.6 0; 0.3 + 0.4 * ra 0.3], [1 2; 3 4], [0.004; 0.004]); t.nodes.is_tip([2 4]) = true; t.nodes.base([2 4]) = [1 3];
t = resolve_anastomosis(t, p);                            % two tips meet
assert(numel(t.edges.node_a) == 3 && ~any(t.nodes.is_tip));
