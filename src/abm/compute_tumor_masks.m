function [closed, enclosed] = compute_tumor_masks(phi_total)
%% ========================================================================
% FILE:         src/abm/compute_tumor_masks.m
% ROLE:         Turn grid cell occupancy into the tumor tissue mask and its hole-filled enclosed mask.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — pure numerical utility (morphological closing + exterior flood fill)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/project_cells_to_grid.m (phi_total)
%   - Downstream Callers:src/abm/apply_tissue_flow.m (enclosed -> src/abm/largest_component.m), src/metrics/compute_growth_metrics.m, src/vasculature/update_host_bed.m
%   - Coupled Modules:   none
%   - Verification Test: tests/unit/test_compute_tumor_masks.m
%
% INPUTS:       phi_total [Ny x Nx] cell area fraction [-]
% OUTPUTS:      closed [Ny x Nx] logical — occupancy after one 3x3 dilate/erode (bridges
%               packing gaps narrower than ~2 grid cells);
%               enclosed [Ny x Nx] logical — closed plus every hole not connected to the
%               domain edge. Voids inside the tumor = enclosed & ~closed.
% ASSUMPTIONS:  The tumor does not touch the domain edge (exterior seeded from the border).
% ========================================================================
k = ones(3);
closed = conv2(double(conv2(double(phi_total > 0), k, 'same') > 0), k, 'same') == 9;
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
