%% ========================================================================
% FILE:         tests/science/test_vegf_steady_profile.m
% ROLE:         Science check: steady VEGF from a line source matches the 1D analytic decay profile.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — analytic limit of SPEC 2.2B: D_v v'' - lambda_v v = -s delta(x - x0), so
%     v = s / (2 sqrt(D_v lambda_v)) exp(-|x - x0| / L), L = sqrt(D_v / lambda_v)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/pde/step_vegf_pde.m, src/pde/build_neumann_laplacian.m, config/default_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
%
% PARAMETERS & UNITS:
%   - Default D_v [mm^2/h], lambda_v [1/h] (L ~ 0.23 mm); dx 20 um; domain 4 mm wide (> 8 L each side,
%     so the Neumann walls are invisible); dt_pde = 1e6 h, so one backward-Euler step is the steady state.
%   - Line source: one pixel column with phi_hyp = 1 and c = 0 (ramp = 1), strength s = k_sec_v dx [mm/h].
%   - Tolerances: decay length 2 %, peak 5 % (discretization O((dx/L)^2) ~ 1 %), mass balance 1e-9 (exact FV identity, including the 1/dt of the single step).
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'));

p = default_params(); q = p.pde; dx = p.domain.dx;
p.time.dt_pde = 1e6;
Nx = round(4 / dx) + 1; Ny = 5; j0 = (Nx + 1) / 2;          % odd Nx: source centred, walls equidistant
grid.phi_hyp = zeros(Ny, Nx); grid.phi_hyp(:, j0) = 1;
v = step_vegf_pde(zeros(Ny, Nx), zeros(Ny, Nx), grid, zeros(Ny, Nx), p);

L = sqrt(q.D_v / q.lambda_v);
x = ((1:Nx) - j0) * dx;
far = x >= 0.1 & x <= 1.0;
c = polyfit(x(far), log(v(3, far)), 1);
peak = q.k_sec_v * dx / (2 * sqrt(q.D_v * q.lambda_v));
fprintf('VEGF line source: decay length %.4f mm (analytic %.4f), peak %.4f (analytic %.4f)\n', -1 / c(1), L, v(3, j0), peak);
assert(abs(-1 / c(1) / L - 1) < 0.02);                      % decay length
assert(abs(v(3, j0) / peak - 1) < 0.05);                    % amplitude at the source
assert(max(abs(v(:, j0 - 10) - v(:, j0 + 10))) < 1e-12 * peak);   % symmetric about the source
assert(max(std(v, 0, 1)) < 1e-12 * peak);                   % uniform along the line (1D problem)
src = q.k_sec_v * sum(grid.phi_hyp(:)); dec = (q.lambda_v + 1 / p.time.dt_pde) * sum(v(:));
assert(abs(dec / src - 1) < 1e-9);                          % FV conservation: decay (+ the 1/dt of one implicit step from v = 0) balances secretion exactly
