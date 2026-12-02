%% ========================================================================
% FILE:         tests/unit/test_adapt_vessel_radii.m
% ROLE:         Unit test: one adaptation step against a hand-assembled stimulus, no-flow and closed segments untouched,
%               clamping to [r_min, r_max], and the no-flowing-segment early return.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Owen2009] Eqs. (1)-(3), Table 3
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/adapt_vessel_radii.m, compute_wss_set_point.m, tests/helpers/make_vessel_graph.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
p = default_params(); q = p.vasc; mmHg = 133.322;
% edge 1 flowing, edge 2 no flow, edge 3 closed (r_eff = 0) but with a stale nonzero Q
v = make_vessel_graph([0 0; 0 0.1; 0 0.2; 0 0.3], [1 2; 2 3; 3 4], [0.005; 0.005; 0.005]);
v.nodes.pressure = 20 * mmHg * ones(4, 1);
v.edges.Q = [q.Q_ref / q.H_in; 0; 1]; v.edges.r_eff(3) = 0;
tau = [1; 0; 0];                                                       % 1 Pa = 10 dyn/cm^2
[w, rel] = adapt_vessel_radii(v, tau, p);
S = log10(10) - q.k_p * log10(compute_wss_set_point(20)) + q.k_m * log10(2) - q.k_s;   % Q_ref / (Q H) = 1
assert(abs(w.edges.r0(1) - 0.005 * (1 + q.eps_adapt * S)) < 1e-15);
assert(abs(rel - abs(q.eps_adapt * S)) < 1e-12);
assert(isequal(w.edges.r0(2:3), [0.005; 0.005]) && isequal(w.edges.r_eff, v.edges.r_eff));   % r_eff is the caller's job
p2 = p; p2.vasc.eps_adapt = 1e3;                                       % huge step: clamp to the bounds
w = adapt_vessel_radii(v, tau, p2); assert(w.edges.r0(1) == q.r_min || w.edges.r0(1) == q.r_max);
v2 = v; v2.edges.Q = [10; 0; 0]; w = adapt_vessel_radii(v2, [1e4; 0; 0], p2);   % high shear and flow: S > 0, grows to r_max
assert(w.edges.r0(1) == q.r_max);
w = adapt_vessel_radii(v2, [1e-6; 0; 0], setfield(p2, 'vasc', setfield(p2.vasc, 'Q_ref', 1e-12)));   % S < 0: shrinks to r_min
assert(w.edges.r0(1) == q.r_min);
v3 = v; v3.edges.Q = [0; 0; 0];                                        % nothing flows: unchanged, rel 0
[w, rel] = adapt_vessel_radii(v3, tau, p); assert(rel == 0 && isequal(w, v3));
