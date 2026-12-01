%% ========================================================================
% FILE:         tests/unit/test_prune_vessels.m
% ROLE:         Unit test: low-WSS timer, reset, pruning after T_prune, parent exemption, orphan removal and renumbering.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Owen2009] Sect. 2.1 pruning rule
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/prune_vessels.m, tests/helpers/make_vessel_graph.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
p = default_params(); dt = p.time.dt_bio; hi = 2 * p.vasc.wss_crit;
% nodes 1-2 parent; 2-3-4 sprout; 5-6 isolated segment
v = make_vessel_graph([0 0; 0 0.1; 0.1 0.1; 0.2 0.1; 0.5 0.5; 0.6 0.5], [1 2; 2 3; 3 4; 5 6], 0.005 * ones(4, 1));
v.nodes.is_parent(1:2) = true;
v1 = prune_vessels(v, [0; hi; 0; NaN], p);                % low WSS everywhere except edge 2 (NaN = unperfused)
assert(isequal(v1.edges.zero_Q_time, [dt; 0; dt; dt]));
v2 = v1; v2.edges.zero_Q_time = [1e3; 1e3; p.vasc.T_prune; 1e3];   % edge 3 at T_prune: the timer increments first, so it is pruned
v2 = prune_vessels(v2, [0; hi; 0; 0], p);
% edge 1 parent-parent: kept; edge 2 high WSS: reset and kept; edge 3: T_prune + dt > T_prune: pruned; edge 4: pruned
assert(numel(v2.edges.node_a) == 2 && isequal(v2.edges.zero_Q_time, [1e3 + dt; 0]));
assert(numel(v2.nodes.id) == 3 && isequal(v2.nodes.id, (1:3)'));   % node 4 (orphan tip), 5, 6 removed; parents kept
assert(isequal([v2.edges.node_a, v2.edges.node_b], [1 2; 2 3]) && isequal(v2.nodes.pos(3, :), [0.1 0.1]));
b = v; b.nodes.base(3:4) = 2; b.edges.zero_Q_time(4) = 1e3; b = prune_vessels(b, [hi; hi; hi; 0], p);   % remove the isolated segment 5-6
assert(numel(b.nodes.id) == 4 && isequal(b.nodes.base(3:4), [2; 2]));   % bases survive renumbering
v3 = v; v3.edges.r_eff(2) = 0;
v3 = prune_vessels(v3, [hi; hi; hi; hi], p);              % collapsed counts as low even with high tau
assert(isequal(v3.edges.zero_Q_time, [0; dt; 0; 0]));
try, prune_vessels(v, [0; 0], p); error('no error'); catch e, assert(strcmp(e.identifier, 'prune_vessels:size')); end
