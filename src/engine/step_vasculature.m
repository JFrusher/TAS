function vessels = step_vasculature(vessels, v_field, grid, params)
%% ========================================================================
% FILE:         src/engine/step_vasculature.m
% ROLE:         Advance the vessel network by one dt_bio: collapse, flow, pruning, sprouting, migration, anastomosis (orchestration only).
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — orchestration of src/vasculature/ (order after [Owen2009] Sect. 2: flow and pruning, then angiogenesis)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/project_cells_to_grid.m (grid.sigma, grid.phi_total), src/pde/step_vegf_pde.m (v_field),
%                        src/vasculature/{apply_stress_collapse, solve_vessel_flow, compute_wall_shear_stress, prune_vessels,
%                        initiate_sprouts, migrate_tips, resolve_anastomosis}.m
%   - Downstream Callers:src/engine/step_simulation.m
%   - Coupled Modules:   src/vasculature/compute_vessel_source_map.m (reads the solved flows)
%   - Verification Test: tests/unit/test_step_vasculature.m, tests/science/test_seed_determinism.m
%
% INPUTS:       vessels graph; v_field [Ny x Nx] VEGF [-]; grid (sigma, phi_total from project_cells_to_grid); params
% OUTPUTS:      vessels after one step
% ASSUMPTIONS:  Boundary pressures (researcher decision 2026-12-01): the parent vessel at x_parent(1) is an artery with
%               both ends at P_in, the one at x_parent(2) a vein with both ends at P_out. Local stress per pixel is the
%               area-weighted mean cell stress, grid.sigma / phi_total (0 where there are no cells). With p_sprout = 0
%               and no sprouts, no random numbers are drawn, so avascular (Gate 1) runs stay bitwise reproducible.
% ========================================================================
q = params.vasc;
S = zeros(size(grid.sigma));
occ = grid.phi_total > 0;
S(occ) = grid.sigma(occ) ./ grid.phi_total(occ);                     % mean compressive stress of the cells in each pixel [Pa]
vessels = apply_stress_collapse(vessels, S, params);
par = find(vessels.nodes.is_parent); x = vessels.nodes.pos(par, 1); y = vessels.nodes.pos(par, 2);
art = par(abs(x - q.x_parent(1)) < 1e-12); vein = par(abs(x - q.x_parent(2)) < 1e-12);
ya = y(abs(x - q.x_parent(1)) < 1e-12); yv = y(abs(x - q.x_parent(2)) < 1e-12);
bc = [art(ya == min(ya)); art(ya == max(ya)); vein(yv == min(yv)); vein(yv == max(yv))];
vessels = solve_vessel_flow(vessels, bc, [q.P_in; q.P_in; q.P_out; q.P_out], params);
vessels = prune_vessels(vessels, compute_wall_shear_stress(vessels), params);
vessels = initiate_sprouts(vessels, v_field, S, params);
vessels = migrate_tips(vessels, v_field, params);
vessels = resolve_anastomosis(vessels, params);
vessels.edges.age = vessels.edges.age + params.time.dt_bio;
end
