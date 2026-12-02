%% ========================================================================
% FILE:         tests/unit/test_branch_tips.m
% ROLE:         Unit test: tip branching — age gate, just-branched and branch-point stops, space test, VEGF
%               dependence, rate, and no random numbers drawn when there is nothing to branch.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Anderson1998] Sect. 4.1 branching conditions (age > psi, free space), checked as stated in branch_tips.m
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/branch_tips.m, src/vasculature/init_host_vessels.m,
%                        src/vasculature/add_vessel_segment.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
p = small_test_params(); d = p.domain; q = p.vasc;
v0 = init_host_vessels(p); n0 = numel(v0.nodes.id); e0 = numel(v0.edges.node_a);
V = 0.5 * ones(d.Ny, d.Nx);
mid = round(d.Ny / 2); s = v0;                            % a 5-segment sprout from the left parent, tip at its end
for k = 1:5, s = add_vessel_segment(s, numel(s.nodes.id) * (k > 1) + mid * (k == 1), v0.nodes.pos(mid, :) + [k * d.dx 0], q.r_sprout); end
tip = numel(s.nodes.id); es = numel(s.edges.node_a);
p.vasc.k_branch = 1e6;                                    % P >= 1: every mature tip fires

rng(1, 'twister'); r0 = rand(1, 3); rng(1, 'twister');
assert(isequaln(branch_tips(v0, V, p), v0) && isequal(rand(1, 3), r0));   % no tips: unchanged, no draws
z = p; z.vasc.k_branch = 0; rng(1, 'twister');
assert(isequaln(branch_tips(s, V, z), s) && isequal(rand(1, 3), r0));     % rate 0: unchanged, no draws

young = s; young.edges.age(e0 + 1:es) = q.T_branch - 1;
assert(isequaln(branch_tips(young, V, p), young));        % younger than T_branch: no branch
old = s; old.edges.age(e0 + 1:es) = q.T_branch + (es - e0:-1:1)';   % oldest segment at the base
rng(2, 'twister'); b = branch_tips(old, V, p);
nb = numel(b.nodes.id);
assert(nb == tip + 1 && b.nodes.is_tip(tip) && b.nodes.is_tip(nb));      % one new tip; the old tip stays a tip
assert(b.edges.node_a(end) == tip && b.edges.r0(end) == q.r_sprout && b.edges.age(end) == 0);
st = b.nodes.pos(nb, :) - b.nodes.pos(tip, :); assert(abs(norm(st) - d.dx) < 1e-12 && abs(st(1)) < 1e-12);   % one dx, at right angles to the +x stem
rng(3, 'twister'); c = branch_tips(b, V, p);              % just branched: old tip has two segments, new branch is young
assert(isequaln(c, b));
t = add_vessel_segment(b, tip, b.nodes.pos(tip, :) + [d.dx 0], q.r_sprout);   % old tip moves on: tip is now a 3-way branch point
assert(nnz(t.nodes.is_tip) == 2);                         % both young tips stop their walk at the branch point
assert(isequaln(branch_tips(t, V, p), t));
assert(isequaln(branch_tips(old, zeros(d.Ny, d.Nx), p), old));            % no VEGF: no branch
w = p; w.vasc.r_anast = 1;                                % every position is within r_anast of another node
assert(isequaln(branch_tips(old, V, w), old));            % no room: no branch
f = p; f.vasc.K_v = 0; f.vasc.k_branch = 0.3 / f.time.dt_bio;   % P = 0.3 per step
N = 400; hits = 0;
for k = 1:N, rng(100 + k, 'twister'); hits = hits + (numel(branch_tips(old, V, f).nodes.id) > tip); end
assert(abs(hits - 0.3 * N) < 5 * sqrt(N * 0.3 * 0.7));   % binomial: within 5 SD of the stated rate
fprintf('test_branch_tips: all assertions passed\n');
