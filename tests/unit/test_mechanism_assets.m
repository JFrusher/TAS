%% ========================================================================
% FILE:         tests/unit/test_mechanism_assets.m
% ROLE:         Unit test: kymograph, network time series and Krogh profile figures write their files from synthetic
%               data, and the network counts (lengths, tips, loops) match a hand-built graph.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — test of visualization and graph counting code
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/{plot_necrosis_kymograph, plot_network_timeseries, plot_krogh_profiles}.m,
%                        tests/helpers/{make_vessel_graph, small_test_params}.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   analysis/build_readme_assets.m
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'analysis'), fullfile(root, 'tests', 'helpers'));
p = small_test_params(); out = tempname(); mkdir(out);
% Square loop 1-2-3-4 between two parent nodes (1, 2) plus a dangling tip 5: E = 5, V = 5, C = 1 -> 1 loop.
v = make_vessel_graph([0.1 0.1; 0.1 0.5; 0.5 0.5; 0.5 0.1; 0.7 0.1], [1 2; 2 3; 3 4; 4 1; 4 5], 0.005 * ones(5, 1));
v.nodes.is_parent(:) = [true; true; false; false; false]; v.nodes.is_tip(:) = [false; false; false; false; true];
v.edges.Q = [1e-5; 1e-5; 1e-5; 1e-5; 0];
cells = struct('pos', [0.5 0.5; 0.6 0.5; 0.5 0.7], 'state', [1; 2; 3]);
snap = struct('t', {48, 96}, 'cells', cells, 'vessels', v);
hist = struct('t', {48, 96}, 'R_eff', {0.1, 0.12}, 'N_prolif', 1, 'N_hyp', 1, 'N_nec', 1);
plot_necrosis_kymograph({snap, snap}, {hist, hist}, {'a', 'b'}, p, fullfile(out, 'k.png'));
m = plot_network_timeseries({snap}, {hist}, {'a'}, p, fullfile(out, 'n.png'));
assert(isequal(m.t, [48; 96]) && all(m.loops == 1) && all(m.tips == 1));
assert(all(abs(m.L_sprout - 1.4) < 1e-12) && all(abs(m.L_perf - 1.2) < 1e-12));   % 0.4 + 0.4 + 0.4 + 0.2; tip segment has no flow
q = struct('x', [0 1], 'c_num', [1 0.5], 'c_exact', [1 0.5], 'd_exact', 0.1, 'd_num', 0.1);
plot_krogh_profiles(struct('slab', q, 'disc', q), 0.3, fullfile(out, 'g.png'));
for f = {'k.png', 'k.pdf', 'n.png', 'n.pdf', 'g.png', 'g.pdf'}
    assert(exist(fullfile(out, f{1}), 'file') == 2);
end
rmdir(out, 's');
