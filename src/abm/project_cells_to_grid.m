function grid = project_cells_to_grid(cells, params)
%% ========================================================================
% FILE:         src/abm/project_cells_to_grid.m
% ROLE:         Deposit per-cell area and stress onto the continuum grid.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — pure numerical utility (nearest-grid-point deposition)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/* (cells), config/default_params.m
%   - Downstream Callers:src/engine/step_simulation.m, src/metrics/compute_growth_metrics.m
%   - Coupled Modules:   src/pde/step_oxygen_pde.m, src/pde/step_vegf_pde.m (read grid)
%   - Verification Test: tests/unit/test_project_cells_to_grid.m
%
% INPUTS:       cells (pos [mm], radius [mm], state, sigma [Pa]); params.domain
% OUTPUTS:      grid.phi_total, phi_viable, phi_hyp [Ny x Nx] cell area fractions [-];
%               grid.sigma [Ny x Nx] area-weighted compressive stress [Pa]
% ASSUMPTIONS:  Each cell deposits its full area pi*r^2/dx^2 into the grid cell holding
%               its centre. Cells outside the domain are an error, not dropped.
% ========================================================================
d = params.domain;
ix = floor(cells.pos(:, 1) / d.dx) + 1;
iy = floor(cells.pos(:, 2) / d.dy) + 1;
if any(ix < 1 | ix > d.Nx | iy < 1 | iy > d.Ny)
    error('project_cells_to_grid:outside', 'A cell centre left the domain.');
end
idx = sub2ind([d.Ny, d.Nx], iy, ix);
a = pi * cells.radius.^2 / (d.dx * d.dy);
viable = cells.state == 1 | cells.state == 2;
dep = @(w) reshape(accumarray(idx, w, [d.Ny * d.Nx, 1]), d.Ny, d.Nx);

grid.phi_total  = dep(a);
grid.phi_viable = dep(a .* viable);
grid.phi_hyp    = dep(a .* (cells.state == 2));
grid.sigma      = dep(a .* cells.sigma);
end
