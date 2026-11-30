function cells = divide_cells(cells, params)
%% ========================================================================
% FILE:         src/abm/divide_cells.m
% ROLE:         Split proliferative cells whose cycle timer reached T_cycle into two daughters.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Drasdo2005] Drasdo & Hoehme (2005). Phys Biol 2(3):133-147.
%                DOI: 10.1088/1478-3975/2/3/001 | Used for: division along a random axis, mechanics resolves overlap
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/update_cell_states.m (age, state)
%   - Downstream Callers:src/engine/step_simulation.m
%   - Coupled Modules:   src/abm/compute_solid_stress.m (relaxes the new overlap)
%   - Verification Test: tests/test_seed_determinism.m
%
% INPUTS:       cells; params.abm (T_cycle, r_cell)
% OUTPUTS:      cells with daughters appended; mother and daughter reset to age 0
% ASSUMPTIONS:  Mother and daughter sit r_cell/2 either side of the old centre on a
%               uniformly random axis (seeded global RNG), both at full radius r_cell.
% ========================================================================
a = params.abm;
m = find(cells.state == 1 & cells.age >= a.T_cycle);
if isempty(m)
    return;
end
th = 2 * pi * rand(numel(m), 1);
off = 0.5 * a.r_cell * [cos(th), sin(th)];
centre = cells.pos(m, :);
cells.pos(m, :) = centre - off;
cells.age(m) = 0;

cells.pos      = [cells.pos; centre + off];
cells.state    = [cells.state; ones(numel(m), 1, 'uint8')];
cells.age      = [cells.age; zeros(numel(m), 1)];
cells.hyp_time = [cells.hyp_time; zeros(numel(m), 1)];
cells.radius   = [cells.radius; a.r_cell * ones(numel(m), 1)];
cells.sigma    = [cells.sigma; cells.sigma(m)];
end
