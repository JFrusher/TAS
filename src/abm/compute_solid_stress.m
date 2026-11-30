function [pos, sigma] = compute_solid_stress(pos, radius, params)
%% ========================================================================
% FILE:         src/abm/compute_solid_stress.m
% ROLE:         Relax cell-cell overlaps by short-range repulsion/adhesion and return per-cell compressive stress.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Drasdo2005] Drasdo & Hoehme (2005). Phys Biol 2(3):133-147.
%                DOI: 10.1088/1478-3975/2/3/001 | Used for: overdamped centre-based repulsion + short-range adhesion
%   - [Helmlinger1997] Helmlinger et al. (1997). Nat Biotechnol 15(8):778-783.
%                DOI: 10.1038/nbt0897-778 | Used for: stress scale compared against sigma_arrest
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/divide_cells.m, src/abm/lyse_necrotic_cells.m, src/abm/find_neighbor_pairs.m
%   - Downstream Callers:src/engine/step_simulation.m
%   - Coupled Modules:   src/abm/update_cell_states.m (reads sigma), src/abm/project_cells_to_grid.m
%   - Verification Test: tests/test_seed_determinism.m
%
% INPUTS:       pos [N x 2] mm; radius [N x 1] mm; params.abm
% OUTPUTS:      pos [N x 2] mm relaxed; sigma [N x 1] compressive stress [Pa]
% ASSUMPTIONS:  Overdamped motion, discretized as n_mech_iter Jacobi sweeps that each
%               remove k_repulsion of every pair's gap error (repulsive if overlapping,
%               beta_adh-weighted attractive within eps_adh of contact). Stress is a
%               linear-elastic readout E_cell * sum(overlap / contact distance).
% ========================================================================
a = params.abm;
N = size(pos, 1);
h = 2 * max(radius) * (1 + a.eps_adh);
for it = 1:a.n_mech_iter
    [I, J, gap, n] = pair_geometry(pos, radius, h);
    w = ones(size(gap));
    w(gap > 0) = a.beta_adh;                                  % Ref: [Drasdo2005] — weaker adhesion branch
    s = 0.5 * a.k_repulsion * w .* gap;                       % each partner moves half the correction
    keep = gap < a.eps_adh * (radius(I) + radius(J));
    s(~keep) = 0;
    pos = pos + [accumarray([I; J], [s .* n(:, 1); -s .* n(:, 1)], [N, 1]), ...
                 accumarray([I; J], [s .* n(:, 2); -s .* n(:, 2)], [N, 1])];
end
[I, J, gap] = pair_geometry(pos, radius, h);
strain = max(-gap, 0) ./ (radius(I) + radius(J));             % overlap strain (geometry, not a field)
sigma = a.E_cell * accumarray([I; J], [strain; strain], [N, 1]);
end

function [I, J, gap, n] = pair_geometry(pos, radius, h)
[I, J] = find_neighbor_pairs(pos, h);
d = pos(J, :) - pos(I, :);
dist = sqrt(sum(d.^2, 2));
if any(dist == 0)
    error('compute_solid_stress:coincident', 'Two cell centres coincide.');
end
n = d ./ dist;
gap = dist - (radius(I) + radius(J));
end
