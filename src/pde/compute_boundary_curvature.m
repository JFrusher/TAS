function kappa = compute_boundary_curvature(inside, params)
%% ========================================================================
% FILE:         src/pde/compute_boundary_curvature.m
% ROLE:         Estimate the curvature of the tumor boundary on the grid from the smoothed tumor mask.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Greenspan1976] Greenspan (1976). J Theor Biol 56(1):229-242.
%                DOI: 10.1016/S0022-5193(76)80054-9 | Used for: curvature kappa in the Laplace-Young
%                boundary condition P = gamma*kappa (form verified in docs/LITERATURE_NOTES.md)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/compute_tumor_masks.m (enclosed tumor mask), config/default_params.m
%   - Downstream Callers:src/abm/apply_tissue_flow.m
%   - Coupled Modules:   src/pde/solve_tissue_pressure.m (uses gamma*kappa as boundary pressure)
%   - Verification Test: tests/unit/test_compute_boundary_curvature.m, tests/science/test_surface_tension_relaxation.m
%
% INPUTS:       inside [Ny x Nx] logical tumor mask; params.domain.dx, params.pde.curv_smooth [mm]
% OUTPUTS:      kappa [Ny x Nx] curvature [1/mm] of the smoothed mask's level sets, kappa = div(n)
%               with n the outward normal; positive on convex parts (disk: 1/R); 0 where the
%               smoothed mask is flat (far from the boundary)
% ASSUMPTIONS:  Gaussian smoothing with sigma = curv_smooth removes the grid staircase; it also
%               damps short boundary wavelengths. Measured at dx = 20 um, R = 0.4 mm: sigma = 3 dx
%               gives +-9 % curvature noise and keeps 68 % of an l = 5 mode (1 dx: +-236 %).
% ========================================================================
dx = params.domain.dx;
s = params.pde.curv_smooth / dx;
r = ceil(3 * s);
[X, Y] = meshgrid(-r:r);
G = exp(-(X.^2 + Y.^2) / (2 * s^2));
phi = conv2(double(inside), G / sum(G(:)), 'same');
[px, py] = gradient(phi, dx);
mag = hypot(px, py);
mag(mag < 1e-9) = Inf;                                % flat regions: no normal, zero curvature
[nxx, ~] = gradient(-px ./ mag, dx);
[~, nyy] = gradient(-py ./ mag, dx);
kappa = nxx + nyy;                                    % Ref: kappa = div(n), outward n = -grad(phi)/|grad(phi)|
end
