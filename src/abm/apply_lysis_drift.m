function pos = apply_lysis_drift(pos, lost, phi_total, params)
%% ========================================================================
% FILE:         src/abm/apply_lysis_drift.m
% ROLE:         Move cells radially inward so the tissue closes the area freed by lysis and any enclosed void.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Greenspan1972] Greenspan (1972). Stud Appl Math 51(4):317-340.
%                DOI: 10.1002/sapm1972514317 | Used for: necrotic volume loss drives inward
%                tissue flow (mass balance), which sets the growth plateau
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/lyse_necrotic_cells.m (lost.pos, lost.area),
%                        src/abm/project_cells_to_grid.m (phi_total), src/abm/compute_tumor_masks.m
%   - Downstream Callers:src/engine/step_simulation.m
%   - Coupled Modules:   src/abm/compute_solid_stress.m (relaxes residual overlaps afterwards)
%   - Verification Test: tests/unit/test_apply_lysis_drift.m, tests/science/test_krogh_diffusion_limit.m
%
% INPUTS:       pos [N x 2] mm; lost.pos [M x 2] mm; lost.area [M x 1] mm^2;
%               phi_total [Ny x Nx] occupancy after lysis [-]; params.domain, params.abm.r_cell
% OUTPUTS:      pos [N x 2] mm after the inward drift
% ASSUMPTIONS:  Radially symmetric incompressible flow about the cell centroid: a disk of
%               radius r that lost area A_in(r) inside it shrinks to r'^2 = r^2 - A_in/pi.
%               Valid for the near-circular avascular phase. Tissue is incompressible, so
%               enclosed voids (enclosed & ~closed grid cells, area dx*dy each) are refilled
%               the same way as lysis losses. Without this, the drift conserved an existing
%               cavity and dissolving necrotic layers grew it ~0.3 um/h (run E evidence).
%               Cells the map would push inside the central r_cell disk (a grid-resolution
%               void larger than their own disk, r^2 < A_in/pi) are packed into that disk with
%               their angle and radial order kept; otherwise several landed on the centroid
%               and coincided (run F crash, t = 449.5 h). Mechanics resolves the overlap.
%               Geometric limit, not a field clip.
% ========================================================================
dom = params.domain;
[closed, enclosed] = compute_tumor_masks(phi_total);
[iy, ix] = find(enclosed & ~closed);                  % Ref: [Greenspan1972] — incompressible tissue fills voids
lost.pos = [lost.pos; ([ix, iy] - 0.5) .* [dom.dx, dom.dy]];
lost.area = [lost.area; dom.dx * dom.dy * ones(numel(ix), 1)];
if isempty(lost.area)
    return;
end
centre = mean(pos, 1);
d = pos - centre;
r = sqrt(sum(d.^2, 2));
rl = sqrt(sum((lost.pos - centre).^2, 2));

% A_in(r_i) = sum of lost area at radii < r_i, via one merged sort
M = numel(rl);
[~, o] = sort([rl; r]);
w = [lost.area; zeros(numel(r), 1)];
cw = cumsum(w(o));
A = zeros(M + numel(r), 1);
A(o) = cw - w(o);                                    % strictly-inside sum for every entry
A_in = A(M + 1:end);

r_new = sqrt(max(r.^2 - A_in / pi, 0));              % Ref: [Greenspan1972] — area-conserving radial map
rc = params.abm.r_cell;
deg = r_new < rc & r > rc;                            % would be pushed into the central cell disk
r_new(deg) = rc * r(deg) / max(r(deg));               % pack them there, radial order kept (distinct)
r_new(r <= rc) = r(r <= rc);                          % cells already at the centre stay
scale = ones(size(r));
scale(r > 0) = r_new(r > 0) ./ r(r > 0);
pos = centre + d .* scale;
end
