%% ========================================================================
% FILE:         tests/science/test_krogh_diffusion_limit.m
% ROLE:         Verify O2 diffusion-consumption against analytical 1D/radial solutions and the avascular plateau at ~1-2 mm with p_sprout = 0.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Krogh1919] Krogh (1919). J Physiol 52(6):409-415. DOI: 10.1113/jphysiol.1919.sp001839 | Used for: supply-limited O2 profile
%   - [Greenspan1972] Greenspan (1972). Stud Appl Math 51(4):317-340. DOI: 10.1002/sapm1972514317 | Used for: necrotic-core plateau
%   - [Folkman1971] Folkman (1971). NEJM 285(21):1182-1186. DOI: 10.1056/NEJM197111182852108 | Used for: 1-2 mm avascular limit
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/pde/step_oxygen_pde.m, src/engine/run_single_simulation.m, src/metrics/compute_dormant_window.m,
%                        config/default_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

p = default_params();
p.pde.P_host = 1e9;                     % host cells pinned to c = c_blood (Dirichlet limit)
p.pde.lambda_c_host = 0;
Ld = sqrt(p.pde.D_c / p.pde.k_uptake_c);  % analytical diffusion length [mm]
dx = p.domain.dx;
Z = zeros(p.domain.Ny, p.domain.Nx);
x = ((1:p.domain.Nx) - 0.5) * dx;
fprintf('Diffusion length sqrt(D/k) = %.1f um\n', 1e3 * Ld);

%% 1D slab: c = cosh(s/L) / cosh(H/L), H measured to the pinned host cell centres
cols = 136:165;                          % 0.6 mm consuming band, full height
g.phi_total = Z; g.phi_total(:, cols) = 1; g.phi_viable = g.phi_total; g.phi_hyp = Z; g.sigma = Z;
c = step_oxygen_pde(g, Z, double(g.phi_total == 0), p);
H = (numel(cols) + 1) * dx / 2;
s = x(cols) - mean(x(cols));
ca = cosh(s / Ld) / cosh(H / Ld);
err1 = max(abs(c(150, cols) - ca));
dh_a = H - Ld * acosh(p.abm.c_hyp * cosh(H / Ld));          % hypoxic depth from host centre
dh_n = H - interp1(c(150, cols(1:15)), abs(s(1:15)), p.abm.c_hyp);
fprintf('1D slab: max |c_num - c_exact| = %.2e; hypoxic depth exact %.1f um, numeric %.1f um\n', err1, 1e3 * dh_a, 1e3 * dh_n);
assert(err1 < 5e-3 && abs(dh_n - dh_a) < 0.25 * dx);

%% Radial disk: c = I0(r/L) / I0(R/L)
R = 0.4;
[X, Y] = meshgrid(x, x);
r = hypot(X - 3, Y - 3);
g.phi_total = double(r < R); g.phi_viable = g.phi_total;
c = step_oxygen_pde(g, Z, double(g.phi_total == 0), p);
Reff = sqrt(nnz(r < R) / pi) * dx + dx / 2;                   % staircase-equivalent radius to host centres
in = r < R;
ca = besseli(0, r(in) / Ld) / besseli(0, Reff / Ld);
e = abs(c(in) - ca);
interior = r(in) < R - 3 * dx;                                % staircase edge is a first-order geometric error
err2 = max(e(interior));
rh_a = Ld * fzero(@(z) besseli(0, z) / besseli(0, Reff / Ld) - p.abm.c_hyp, [0, Reff / Ld]);
rh_n = interp1(c(150, 151:170), r(150, 151:170), p.abm.c_hyp);
fprintf('Radial: max |c_num - c_exact| interior %.2e, at staircase edge %.2e; hypoxic onset radius exact %.1f um, numeric %.1f um\n', ...
    err2, max(e), 1e3 * rh_a, 1e3 * rh_n);
assert(err2 < 0.02 && abs(rh_n - rh_a) < dx);

%% Gate 1: avascular spheroid (p_sprout = 0) has a dormant window (SPEC 6, redefined 2026-11-30)
% D in 1-2 mm with |dR/dt| < 0.2 um/h for >= 200 h, with a necrotic core and a proliferating rim.
% The later edge instability is reported as an observable, not a failure (docs/EXPERIMENT_LOG.md).
q = default_params();
assert(q.vasc.p_sprout == 0);
[st, h] = run_single_simulation(q);
w = compute_dormant_window([h.t], 2 * [h.R_eff], q.gate);
fprintf('Dormant window: %.0f h (%.0f-%.0f h) at mean D = %.3f mm; final D %.3f mm at %g h; N_prolif %d, N_hyp %d, N_nec %d\n', ...
    w.duration_h, w.t_start_h, w.t_end_h, w.D_mean_mm, 2 * h(end).R_eff, h(end).t, h(end).N_prolif, h(end).N_hyp, h(end).N_nec);
assert(w.passes);
k = find([h.t] >= w.t_start_h & [h.t] <= w.t_end_h);
assert(all([h(k).N_nec] > 0) && all([h(k).N_prolif] > 0));   % necrotic core + proliferating rim throughout
