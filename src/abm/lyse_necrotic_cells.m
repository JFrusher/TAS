function [cells, lost] = lyse_necrotic_cells(cells, params)
%% ========================================================================
% FILE:         src/abm/lyse_necrotic_cells.m
% ROLE:         Shrink necrotic cells at rate k_lys and remove those below r_min_frac * r_cell.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Greenspan1972] Greenspan (1972). Stud Appl Math 51(4):317-340.
%                DOI: 10.1002/sapm1972514317 | Used for: necrotic volume loss balancing rim proliferation
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/update_cell_states.m (state)
%   - Downstream Callers:src/engine/step_simulation.m
%   - Coupled Modules:   src/abm/apply_tissue_flow.m (moves cells into the freed area)
%   - Verification Test: tests/unit/test_lyse_necrotic_cells.m
%
% INPUTS:       cells; params.abm (k_lys, r_min_frac, r_cell); params.time.dt_bio
% OUTPUTS:      cells with necrotic radii shrunk and dissolved cells deleted;
%               lost.pos [M x 2] mm, lost.area [M x 1] mm^2 — area freed this step, per necrotic cell
% ASSUMPTIONS:  Area decays as exp(-k_lys t), so radius decays at k_lys/2. Deterministic.
% ========================================================================
a = params.abm;
nec = cells.state == 3;
r_old = cells.radius(nec);
cells.radius(nec) = r_old * exp(-0.5 * a.k_lys * params.time.dt_bio);  % Ref: SPEC 2.3 — k_lys

keep = cells.radius >= a.r_min_frac * a.r_cell;
lost.pos = cells.pos(nec, :);
lost.area = pi * (r_old.^2 - (cells.radius(nec) .* keep(nec)).^2);   % removed cells free all their area
for f = fieldnames(cells)'
    cells.(f{1}) = cells.(f{1})(keep, :);
end
end
