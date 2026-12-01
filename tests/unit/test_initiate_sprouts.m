%% ========================================================================
% FILE:         tests/unit/test_initiate_sprouts.m
% ROLE:         Unit test: sprout initiation — off switch, perfusion/stress/threshold gating, Notch spacing, direction, rate, determinism.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Owen2009] Eq. (7) and exclusion radius
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/initiate_sprouts.m, src/vasculature/init_host_vessels.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
p = small_test_params(); d = p.domain; [X, ~] = meshgrid(((1:d.Nx) - 0.5) * d.dx);
v0 = init_host_vessels(p); n0 = numel(v0.nodes.id); e0 = numel(v0.edges.node_a);
vp = v0; vp.nodes.pressure(:) = 2500;                     % perfused
V = 0.1 + 0.2 * X;                                        % VEGF rising in +x
Z = zeros(d.Ny, d.Nx);
p.vasc.p_sprout = 0;
assert(isequaln(initiate_sprouts(vp, V, Z, p), vp));      % off switch
p.vasc.p_sprout = 1e6;                                     % P >= 1: every candidate fires
assert(isequaln(initiate_sprouts(v0, V, Z, p), v0));       % unperfused (NaN pressure): nothing
rng(1, 'twister'); v = initiate_sprouts(vp, V, Z, p);
ns = numel(v.nodes.id) - n0; base = v.edges.node_a(e0 + 1:end); tip = v.edges.node_b(e0 + 1:end);
assert(ns > 0 && ns == numel(base) && all(v.nodes.is_tip(tip)) && all(v.nodes.is_parent(base)));
B = v.nodes.pos(base, :); D2 = (B(:, 1) - B(:, 1)').^2 + (B(:, 2) - B(:, 2)').^2;
assert(all(D2(~eye(ns)) >= p.vasc.d_notch^2 - 1e-12));   % Delta-Notch spacing between new sprouts
dv = abs(v.nodes.pos(tip, :) - B - [d.dx 0]); assert(all(dv(:) < 1e-12));   % one grid step up the VEGF gradient (+x)
assert(abs(ns - 2 * (1 + floor((d.Ly - d.dy) / p.vasc.d_notch))) <= 2);   % ~ every d_notch along both parent vessels
assert(all(v.edges.r0(e0 + 1:end) == p.vasc.r_sprout));
S = Z; S(:, floor(p.vasc.x_parent(1) / d.dx) + 1) = 2 * p.vasc.sigma_collapse;   % compress the left parent
rng(1, 'twister'); w = initiate_sprouts(vp, V, S, p);
assert(all(w.nodes.pos(w.edges.node_a(e0 + 1:end), 1) == p.vasc.x_parent(2)));   % only the right parent sprouts
q = p; q.vasc.v_thresh = 1;                                % above every VEGF value
assert(isequaln(initiate_sprouts(vp, V, Z, q), vp));
q = p; q.vasc.d_notch = 0; q.vasc.p_sprout = 0.3 / q.time.dt_bio; q.vasc.K_v = 0;   % P = 0.3 per node, no spacing
rng(2, 'twister'); w = initiate_sprouts(vp, V, Z, q); k = numel(w.nodes.id) - n0;
assert(abs(k - 0.3 * n0) < 5 * sqrt(n0 * 0.3 * 0.7));     % binomial: within 5 SD of the stated rate
rng(3, 'twister'); a = initiate_sprouts(vp, V, Z, q); rng(3, 'twister'); b = initiate_sprouts(vp, V, Z, q);
assert(isequaln(a, b));                                     % deterministic for a given seed
q.vasc.p_sprout = 1e6; rng(4, 'twister'); w = initiate_sprouts(vp, 0.5 * ones(d.Ny, d.Nx), Z, q);   % flat VEGF: random direction
st = w.nodes.pos(w.edges.node_b(e0 + 1:end), :) - w.nodes.pos(w.edges.node_a(e0 + 1:end), :);
assert(all(abs(hypot(st(:, 1), st(:, 2)) - d.dx) < 1e-12) && std(atan2(st(:, 2), st(:, 1))) > 0.5);
