%% ========================================================================
% FILE:         tests/science/test_tension_fraction_run_grid.m
% ROLE:         Measure the delivered fraction f_l of the ideal Hele-Shaw relaxation rate on the run grid at the plateau radius.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Greenspan1976] Greenspan (1976). J Theor Biol 56(1):229-242. DOI: 10.1016/S0022-5193(76)80054-9
%                | Used for: Darcy flow with surface tension P = gamma*kappa
%   - Ideal rate d(delta)/dt = -gamma l (l^2 - 1) delta / R^3 (docs/STABILITY_THEORY.md Eq. 6);
%     f_l = numeric boundary velocity / ideal (docs/STABILITY_THEORY.md section 6, step 2)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   config/default_params.m (dx, curv_smooth), src/pde/solve_tissue_pressure.m,
%                        src/pde/compute_boundary_curvature.m
%   - Downstream Callers:tests/run_all_tests.m; f_l feeds analysis/predict_edge_instability.m
%   - Coupled Modules:   src/abm/apply_tissue_flow.m; tests/science/test_surface_tension_relaxation.m (same method)
%   - Verification Test: (this file)
%
% PARAMETERS & UNITS:
%   - R: plateau radius [mm] (0.55, from the report's 1.09-1.10 mm plateau diameter)
%   - delta: perturbation amplitude [mm] (1 and 2 dx: agreement checks linearity)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'));
p = default_params();                                       % run grid: dx = 20 um, curv_smooth = 60 um
L = 1.6; n = round(L / p.domain.dx);
p.domain.Lx = L; p.domain.Ly = L; p.domain.Nx = n; p.domain.Ny = n;
[X, Y] = meshgrid(((1:n) - 0.5) * p.domain.dx);
th = atan2(Y - L/2, X - L/2); r = hypot(X - L/2, Y - L/2);
R = 0.55; gamma = 1; ls = 2:13; deltas = [1 2] * p.domain.dx;
ang = linspace(-pi, pi, 721)'; ang(end) = [];

%% Delivered fraction f_l for l = 2..13 at two amplitudes
f = zeros(numel(deltas), numel(ls));
for j = 1:numel(deltas)
    delta = deltas(j);
    for i = 1:numel(ls)
        l = ls(i);
        inside = r < R + delta * cos(l * th);
        P_out = gamma * compute_boundary_curvature(inside, p);
        P = solve_tissue_pressure(zeros(size(inside)), inside, P_out, p);
        P(~inside) = NaN;                                   % one-sided: gradient from inside values only
        [Px, Py] = gradient(P, p.domain.dx);
        rb = R + delta * cos(l * ang) - 2 * p.domain.dx;    % sample just inside the boundary
        xs = L/2 + rb .* cos(ang); ys = L/2 + rb .* sin(ang);
        V = -(interp2(X, Y, Px, xs, ys) .* cos(ang) + interp2(X, Y, Py, xs, ys) .* sin(ang));
        ok = isfinite(V);
        vl = 2 * mean(V(ok) .* cos(l * ang(ok)));           % cos(l theta) amplitude of V
        f(j, i) = vl / (-gamma * l * (l^2 - 1) * delta / R^3);
    end
end
fprintf('Tension fraction f_l at R = %.2f mm, dx = %.0f um, curv_smooth = %.0f um\n', R, 1e3 * p.domain.dx, 1e3 * p.pde.curv_smooth);
fprintf('  l        '); fprintf('%6d', ls); fprintf('\n');
for j = 1:numel(deltas)
    fprintf('  d=%2.0f um ', 1e3 * deltas(j)); fprintf('%6.2f', f(j, :)); fprintf('\n');
end
assert(all(isfinite(f(:))) && all(f(:) > 0));               % tension relaxes every mode, never drives it
