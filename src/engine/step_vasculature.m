function vessels = step_vasculature(vessels, v_field, grid, params)
%% ========================================================================
% FILE:         src/engine/step_vasculature.m
% ROLE:         Advance the vessel network by one dt_bio: collapse, flow and radius adaptation, pruning, sprouting, branching, migration, anastomosis (orchestration only).
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — orchestration of src/vasculature/ (order after [Owen2009] Sect. 2: flow and pruning, then angiogenesis)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/project_cells_to_grid.m (grid.sigma, grid.phi_total), src/pde/step_vegf_pde.m (v_field),
%                        src/engine/relax_vessel_network.m (collapse, flow, adaptation),
%                        src/vasculature/{compute_wall_shear_stress, prune_vessels,
%                        initiate_sprouts, branch_tips, migrate_tips, resolve_anastomosis}.m
%   - Downstream Callers:src/engine/step_simulation.m
%   - Coupled Modules:   src/vasculature/compute_vessel_source_map.m (reads the solved flows)
%   - Verification Test: tests/unit/test_step_vasculature.m, tests/science/test_seed_determinism.m
%
% INPUTS:       vessels graph; v_field [Ny x Nx] VEGF [-]; grid (sigma, phi_total from project_cells_to_grid); params
% OUTPUTS:      vessels after one step
% ASSUMPTIONS:  Boundary pressures (researcher decision 2026-12-01, revised the same day after the coupled smoke test):
%               each parent vessel has its inlet (y = 0 end) at P_in and its outlet (y = Ly end) at P_out, so pressure
%               falls along it and a loop joining two points of one parent carries flow. Local stress per pixel is the
%               area-weighted mean cell stress, grid.sigma / phi_total (0 where there are no cells). With p_sprout = 0
%               and no sprouts, no random numbers are drawn, so avascular (Gate 1) runs stay bitwise reproducible.
% ========================================================================
q = params.vasc;
S = zeros(size(grid.sigma));
occ = grid.phi_total > 0;
S(occ) = grid.sigma(occ) ./ grid.phi_total(occ);                     % mean compressive stress of the cells in each pixel [Pa]
par = find(vessels.nodes.is_parent); y = vessels.nodes.pos(par, 2);
bc = [par(y == min(y)); par(y == max(y))];                          % inlet and outlet ends of every parent vessel
vessels = relax_vessel_network(vessels, S, bc, [repmat(q.P_in, nnz(y == min(y)), 1); repmat(q.P_out, nnz(y == max(y)), 1)], params);   % collapse, flow, adaptation
vessels = prune_vessels(vessels, compute_wall_shear_stress(vessels), params);
vessels = initiate_sprouts(vessels, v_field, S, params);
vessels = branch_tips(vessels, v_field, params);
vessels = migrate_tips(vessels, v_field, params);
vessels = resolve_anastomosis(vessels, params);
vessels.edges.age = vessels.edges.age + params.time.dt_bio;
end
