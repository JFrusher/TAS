%% ========================================================================
% FILE:         tests/science/test_radius_adaptation.m
% ROLE:         Science check: radius adaptation reaches the analytic equilibrium S_tot = 0 of a single vessel, and its
%               converged radii do not depend on the pseudo-time step eps_t (justifies eps_t = 1e-2 vs Owen's 1e-4).
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Owen2009] Eqs. (1)-(3), (18), (22), Table 3 (adaptation law, Poiseuille flow, eps_t = 1e-4, R_reltol = 1e-4)
%   - [Pries2001] equilibrium of structural adaptation: S_tot = 0
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/engine/relax_vessel_network.m, src/vasculature/{adapt_vessel_radii, compute_wss_set_point,
%                        compute_blood_viscosity}.m, tests/helpers/{make_vessel_graph, small_test_params}.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
%
% ASSUMPTIONS:  The stop rule max |dR/R| < R_reltol is |S_tot| < R_reltol / eps_t for unclamped segments, so each
%               eps_t is run with R_reltol = 0.01 eps_t (the same stimulus tolerance |S_tot| < 0.01).
%               S_tot(R) of a single vessel at fixed end pressures is not monotonic (L = 0.8 mm: +7.8, +2.3, -0.02,
%               -0.14, +0.23 at R = 1, 4, 10, 20, 50 um): a stable root near 10 um and an unstable one above 20 um,
%               where the metabolic stimulus vanishes and S_tot rises with log tau_w (the known high-flow instability
%               of the reduced law). A segment starting at r_sprout = 4 um reaches the stable root.
%               Measured (single vessel): radius error vs R* = -0.78 %, -0.08 %, -0.008 % at |S_tot| < 1e-2, 1e-3, 1e-4,
%               identical to 4 digits for eps_t = 1e-2 and 1e-3. Defaults (eps_t 1e-2, R_reltol 1e-4) mean |S_tot| < 0.01.
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
p = small_test_params(); q = p.vasc; mmHg = 133.322; Z = zeros(p.domain.Ny, p.domain.Nx);
p.vasc.adapt_max_iter = 2e6;

%% (a) Single vessel between fixed pressures: iterated radius = root of S_tot(R) = 0
L = 0.8; dP = 10 * mmHg; Pm = 20;                                       % mm, Pa, mmHg (mean of 25 and 15)
Stot = @(R) log10(10 * R * dP / (2 * L)) - q.k_p * log10(compute_wss_set_point(Pm)) ...
          + q.k_m * log10(q.Q_ref / (pi * R^4 * dP / (8 * compute_blood_viscosity(R, q.H_in, p) * L) * q.H_in) + 1) - q.k_s;
assert(Stot(q.r_min) > 0 && Stot(0.02) < 0);                            % stable root in [r_min, 20 um] (S falls through 0)
R_star = fzero(Stot, [q.r_min, 0.02]);
v = make_vessel_graph([0.1 0.1; 0.1 0.9], [1 2], 0.004);
w = relax_vessel_network(v, Z, [1; 2], [25; 15] * mmHg, p);
assert(abs(w.edges.r0 / R_star - 1) < 1e-2 && abs(Stot(w.edges.r0)) <= 0.01);   % S_tot is flat near the root: |S| < 0.01 gives 0.8 %
printf('single vessel: R* = %.3f um (fzero), relaxed %.3f um\n', 1e3 * R_star, 1e3 * w.edges.r0);

%% (b) Network: converged radii independent of eps_t at a fixed stimulus tolerance
pos = [0.1 0.1; 0.1 0.3; 0.1 0.5; 0.1 0.7; 0.1 0.9; 0.9 0.1; 0.9 0.3; 0.9 0.5; 0.9 0.7; 0.9 0.9; 0.5 0.45];
ed = [1 2; 2 3; 3 4; 4 5; 6 7; 7 8; 8 9; 9 10; 2 11; 11 9; 3 11; 11 8];   % two parents; diagonal bridges carry flow
v = make_vessel_graph(pos, ed, [0.01 * ones(8, 1); 0.004 * ones(4, 1)]);
bc = [1; 6; 5; 10]; bp = [25; 25; 15; 15] * mmHg;
r = zeros(numel(ed(:, 1)), 3); eps_t = [1e-2, 1e-3, 1e-4];
for k = 1:3
    pk = p; pk.vasc.eps_adapt = eps_t(k); pk.vasc.R_reltol = 0.01 * eps_t(k);
    w = relax_vessel_network(v, Z, bc, bp, pk); r(:, k) = w.edges.r0;
end
dev = max(abs(r(:, 1:2) ./ r(:, 3) - 1), [], 1);
printf('network: max |r/r(eps 1e-4) - 1| = %.2g (eps 1e-2), %.2g (eps 1e-3); bridge radii %s um\n', dev, mat2str(1e3 * r(9:12, 1)', 3));
assert(all(dev < 1e-3));                                                % same tolerance, any eps_t: same radii
assert(all(abs(r(9:12, 1) - 0.004) > 1e-4));                             % the bridges did adapt
