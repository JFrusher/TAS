function [closed, enclosed] = compute_tumor_masks(phi_total, params)
%% ========================================================================
% FILE:         src/abm/compute_tumor_masks.m
% ROLE:         Turn grid cell occupancy into the tumor tissue mask and its hole-filled enclosed mask.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — pure numerical utility (morphological closing + exterior flood fill)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/project_cells_to_grid.m (phi_total), config/default_params.m (r_cell, dx, dy)
%   - Downstream Callers:src/abm/apply_tissue_flow.m (enclosed -> src/abm/largest_component.m), src/metrics/compute_growth_metrics.m, src/vasculature/update_host_bed.m
%   - Coupled Modules:   none
%   - Verification Test: tests/unit/test_compute_tumor_masks.m, tests/science/test_mask_grid_independence.m
%
% INPUTS:       phi_total [Ny x Nx] cell area fraction [-]; params.abm.r_cell [mm], params.domain.dx, dy [mm]
% OUTPUTS:      closed [Ny x Nx] logical — occupancy after one square dilate/erode of half-width
%               round(2 r_cell / dx) pixels (bridges gaps up to ~two cell diameters);
%               enclosed [Ny x Nx] logical — closed plus every hole not connected to the
%               domain edge. Voids inside the tumor = enclosed & ~closed.
% ASSUMPTIONS:  The tumor does not touch the domain edge (exterior seeded from the border).
%               phi_total > 0 marks pixels holding a cell centre, so the closing must span the
%               centre spacing in physical units: half-width 2 r_cell [Assumed — derived from r_cell].
%               It is the former 3x3 stencil at dx = 20 um. A grid-fixed 3x3 made late D grid-dependent
%               (run W: +35 %); a radius-r_cell closing left 175 spurious voids at dx 10 um (EXPERIMENT_LOG 2.0a).
%               Square pixels only (dx = dy).
% ========================================================================
if params.domain.dx ~= params.domain.dy
    error('compute_tumor_masks:pixels', 'Square pixels required: dx %g ~= dy %g.', params.domain.dx, params.domain.dy);
end
k = ones(2 * round(2 * params.abm.r_cell / params.domain.dx) + 1);
closed = conv2(double(conv2(double(phi_total > 0), k, 'same') > 0), k, 'same') == numel(k);
ext = false(size(closed));
ext([1 end], :) = ~closed([1 end], :);
ext(:, [1 end]) = ~closed(:, [1 end]);
prev = -1;
while nnz(ext) ~= prev                                % flood the outside through 4-neighbours
    prev = nnz(ext);
    ext = ~closed & (ext | circshift(ext, 1, 1) | circshift(ext, -1, 1) | circshift(ext, 1, 2) | circshift(ext, -1, 2));
end
enclosed = ~ext;
end
