%% ========================================================================
% FILE:         tests/science/test_mass_conservation.m
% ROLE:         Verify flux conservation and global mass balance of the PDE solvers under zero-flux Neumann walls.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [LeVeque2007] LeVeque (2007). SIAM. DOI: 10.1137/1.9780898717839 | Used for: conservative FV discretization
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/pde/build_neumann_laplacian.m, src/pde/step_vegf_pde.m, src/pde/step_oxygen_pde.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

p = small_test_params();
Z = zeros(p.domain.Ny, p.domain.Nx);
g.phi_total = Z; g.phi_viable = Z; g.phi_hyp = Z; g.sigma = Z;
dt = p.time.dt_pde;

%% Pure diffusion conserves total VEGF to round-off over 100 steps, stays non-negative
q = p; q.pde.lambda_v = 0; q.pde.k_uptake_v = 0;
set_sim_rng(11);
v0 = rand(size(Z)); v0(1:10, :) = 0;         % zero block: diffusion must not create negatives
v = v0;
for k = 1:100, v = step_vegf_pde(v, ones(size(Z)), g, Z, q); end
relErr = abs(sum(v(:)) - sum(v0(:))) / sum(v0(:));
fprintf('VEGF pure-diffusion mass drift after 100 steps: %.2e (relative)\n', relErr);
assert(relErr / 100 < 1e-12 && min(v(:)) >= 0);   % operator is exact (next section); drift = solver round-off

%% Wall flux is zero: Laplacian column sums vanish
L = build_neumann_laplacian(p.domain.Ny, p.domain.Nx, p.domain.dx);
assert(max(abs(sum(L, 1))) == 0);               % exactly zero, not just small

%% VEGF global budget with source, uptake and decay: d(mass) = dt*(sum S - sum (U+lambda) v1)
gh = g; gh.phi_hyp(20:30, 20:30) = 1;
vm = Z; vm(:, 5) = 1;
c = Z + p.abm.c_nec;                          % full secretion ramp
v0 = 0.1 * ones(size(Z));
v1 = step_vegf_pde(v0, c, gh, vm, p);
S = p.pde.k_sec_v * gh.phi_hyp;
U = p.pde.k_uptake_v * vm + p.pde.lambda_v;
res = sum(v1(:) - v0(:)) - dt * (sum(S(:)) - sum(U(:) .* v1(:)));
fprintf('VEGF budget residual: %.2e (relative)\n', abs(res) / sum(v1(:)));
assert(abs(res) / sum(v1(:)) < 1e-12);

%% Oxygen quasi-steady budget: total supply equals total uptake
gt = g; gt.phi_total(15:35, 15:35) = 1; gt.phi_viable(15:35, 15:35) = 1;
c = step_oxygen_pde(gt, vm, double(gt.phi_total == 0), p);
host = double(gt.phi_total == 0);           % host_bed passed to the solver
P = p.pde.P_c * vm + p.pde.P_host * host;
U = p.pde.k_uptake_c * gt.phi_viable + p.pde.lambda_c_host * host;
supply = sum(P(:) .* (p.pde.c_blood - c(:)));
res = abs(supply - sum(U(:) .* c(:))) / supply;
fprintf('O2 supply/uptake balance residual: %.2e (relative)\n', res);
assert(res < 1e-10);
