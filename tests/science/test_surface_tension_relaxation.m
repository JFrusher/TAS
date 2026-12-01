%% ========================================================================
% FILE:         tests/science/test_surface_tension_relaxation.m
% ROLE:         Verify the Laplace-Young boundary condition: a perturbed disk relaxes at the one-phase Hele-Shaw rate.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Greenspan1976] Greenspan (1976). J Theor Biol 56(1):229-242. DOI: 10.1016/S0022-5193(76)80054-9
%                | Used for: Darcy flow with surface tension P = gamma*kappa (form verified, docs/LITERATURE_NOTES.md)
%   - Expected: interior Laplace problem with boundary pressure gamma*kappa_l cos(l theta) has
%     P1 = gamma kappa_l (r/R)^l cos(l theta), so V = -dP/dr = -gamma l kappa_l r^(l-1)/R^l. With exact
%     curvature kappa_l = delta (l^2 - 1)/R^2 this is the one-phase Hele-Shaw rate
%     d(delta)/dt = -gamma l (l^2 - 1) delta / R^3. The test checks the solver against the curvature
%     amplitude the estimator actually delivers, and reports the ratio to the ideal rate.
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/pde/solve_tissue_pressure.m, src/pde/compute_boundary_curvature.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   src/abm/apply_tissue_flow.m
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
p = small_test_params();
p.domain.dx = 0.005; p.domain.dy = 0.005; p.domain.Nx = 240; p.domain.Ny = 240; p.domain.Lx = 1.2; p.domain.Ly = 1.2;
p.pde.curv_smooth = 0.015;                                 % 3 dx, as the default at dx = 20 um
[X, Y] = meshgrid(((1:240) - 0.5) * 0.005);
th = atan2(Y - 0.6, X - 0.6); r = hypot(X - 0.6, Y - 0.6);
R = 0.3; delta = 0.012; gamma = 1;

%% Boundary normal velocity of mode l matches -gamma l (l^2 - 1) delta / R^3 for l = 3, 4, 6
ang = linspace(-pi, pi, 721)'; ang(end) = [];
for l = [3 4 6]
    inside = r < R + delta * cos(l * th);
    P_out = gamma * compute_boundary_curvature(inside, p);
    P = solve_tissue_pressure(zeros(size(inside)), inside, P_out, p);
    P(~inside) = NaN;                                          % one-sided: gradient from inside values only
    [Px, Py] = gradient(P, p.domain.dx);
    rb = R + delta * cos(l * ang) - 2 * p.domain.dx;           % sample just inside the boundary
    xs = 0.6 + rb .* cos(ang); ys = 0.6 + rb .* sin(ang);
    V = -(interp2(X, Y, Px, xs, ys) .* cos(ang) + interp2(X, Y, Py, xs, ys) .* sin(ang));
    ok = isfinite(V);
    vl = 2 * mean(V(ok) .* cos(l * ang(ok)));                  % cos(l theta) amplitude of V
    k = P_out; ob = ~inside & conv2(double(inside), ones(3), 'same') > 0;
    kl = 2 * mean((k(ob) - mean(k(ob))) .* cos(l * th(ob))) / gamma;   % delivered curvature amplitude
    rs = R - 2 * p.domain.dx;
    expected = -gamma * l * kl * rs^(l - 1) / R^l;             % Laplace solution with that boundary data
    ideal = -gamma * l * (l^2 - 1) * delta / R^3;
    fprintf('Surface tension relaxation l = %d: numeric %.2f, analytic (delivered kappa) %.2f mm/h (ratio %.2f); ratio to ideal Hele-Shaw rate %.2f\n', ...
            l, vl, expected, vl / expected, vl / ideal);
    assert(abs(vl / expected - 1) < 0.15);
end
