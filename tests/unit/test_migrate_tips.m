%% ========================================================================
% FILE:         tests/unit/test_migrate_tips.m
% ROLE:         Unit test: tip migration — no tips, pure chemotactic drift, random-walk spread, domain edge, determinism.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Owen2009] Eq. (8), continuum limit: drift chi grad(v), mean squared step 4 D dt in 2D
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/migrate_tips.m, tests/helpers/make_vessel_graph.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
p = small_test_params(); d = p.domain; dt = p.time.dt_bio; [X, ~] = meshgrid(((1:d.Nx) - 0.5) * d.dx);
[I, J] = ndgrid(1:40, 1:50); pos = [0.25 + 0.0125 * I(:), 0.2 + 0.01 * J(:)]; n = size(pos, 1);   % 2000 tips >= 5 random-step SD from the edges
v0 = make_vessel_graph(pos, zeros(0, 2), zeros(0, 1)); v0.nodes.is_tip(:) = true;
assert(isequaln(migrate_tips(make_vessel_graph(pos, zeros(0, 2), zeros(0, 1)), X, p), make_vessel_graph(pos, zeros(0, 2), zeros(0, 1))));   % no tips
q = p; q.vasc.D_tip = 0; q.vasc.chi_tip = 0.05; v = migrate_tips(v0, 2 * X, q);     % grad v = (2, 0) /mm: 0.05 mm per step
st = v.nodes.pos(n + 1:end, :) - pos;
assert(max(abs(st(:, 1) - 0.05 * 2 * dt)) < 1e-9 && max(abs(st(:, 2))) < 1e-9);      % drift chi grad(v) dt, interior pixels
assert(~any(v.nodes.is_tip(1:n)) && all(v.nodes.is_tip(n + 1:end)) && numel(v.edges.node_a) == n);
q = p; q.vasc.chi_tip = 0; rng(1, 'twister'); v = migrate_tips(v0, X, q);
st = v.nodes.pos(n + 1:end, :) - pos; msd = mean(sum(st.^2, 2));
assert(abs(msd / (4 * q.vasc.D_tip * dt) - 1) < 0.1 && abs(mean(st(:, 1))) < 5 * sqrt(2 * q.vasc.D_tip * dt / n));   % random walk
rng(1, 'twister'); w = migrate_tips(v0, X, q); assert(isequaln(v, w));               % deterministic per seed
e = make_vessel_graph([1e-4 0.5], zeros(0, 2), zeros(0, 1)); e.nodes.is_tip(1) = true;
q = p; q.vasc.D_tip = 0; q.vasc.chi_tip = 1;
assert(isequaln(migrate_tips(e, -X, q), e));                                          % step out of the domain: not taken
