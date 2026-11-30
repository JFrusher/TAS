function cells = lyse_necrotic_cells(cells, params)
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
%   - Coupled Modules:   src/abm/compute_solid_stress.m (adhesion pulls neighbours into freed space)
%   - Verification Test: tests/test_krogh_diffusion_limit.m
%
% INPUTS:       cells; params.abm (k_lys, r_min_frac, r_cell); params.time.dt_bio
% OUTPUTS:      cells with necrotic radii shrunk and dissolved cells deleted
% ASSUMPTIONS:  Area decays as exp(-k_lys t), so radius decays at k_lys/2. Deterministic.
% ========================================================================
a = params.abm;
nec = cells.state == 3;
cells.radius(nec) = cells.radius(nec) * exp(-0.5 * a.k_lys * params.time.dt_bio);  % Ref: SPEC 2.3 — k_lys

keep = cells.radius >= a.r_min_frac * a.r_cell;
for f = fieldnames(cells)'
    cells.(f{1}) = cells.(f{1})(keep, :);
end
end
