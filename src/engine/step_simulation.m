function state = step_simulation(state, params)
%% ========================================================================
% FILE:         src/engine/step_simulation.m
% ROLE:         Advance the coupled state by one dt_bio via operator splitting (no physics here).
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — orchestration (SPEC 2.1 operator splitting)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/project_cells_to_grid.m, src/engine/step_vasculature.m, src/vasculature/compute_vessel_source_map.m,
%                        src/vasculature/update_host_bed.m,
%                        src/pde/step_oxygen_pde.m, src/pde/step_vegf_pde.m, src/abm/update_cell_states.m, src/abm/apply_apoptosis.m,
%                        src/abm/divide_cells.m, src/abm/lyse_necrotic_cells.m, src/abm/apply_tissue_flow.m,
%                        src/abm/compute_solid_stress.m
%   - Downstream Callers:src/engine/run_single_simulation.m, tests/test_seed_determinism.m
%   - Coupled Modules:   src/engine/init_simulation_state.m
%   - Verification Test: tests/test_seed_determinism.m
%
% INPUTS:       state at t; params
% OUTPUTS:      state at t + dt_bio; state.counts.born/died/removed accumulate this step's divisions, necrotic transitions and lysed removals
% ASSUMPTIONS:  Order: vasculature (collapse, flow, pruning, sprouting, migration, anastomosis; uses the previous
%               step's VEGF) -> fields from current cells and vessels (O2 from perfused ones, VEGF uptake by all, both weighted by radius; rules params.vasc.o2_map / vegf_map) -> phenotypes -> division -> lysis ->
%               tissue flow (lysis losses + rate-limited voids) -> mechanics.
%               fields.sigma lags mechanics by one step (deposited at step start).
% ========================================================================
grid = project_cells_to_grid(state.cells, params);
state.vessels = step_vasculature(state.vessels, state.fields.v, grid, params);   % VEGF from the previous step
o2map = compute_vessel_source_map(state.vessels, params, params.vasc.o2_map);     % O2 only from vessels that carry flow
vegfmap = compute_vessel_source_map(state.vessels, params, params.vasc.vegf_map); % every endothelial cell takes up VEGF
state.fields.sigma = grid.sigma;
state.fields.host_bed = update_host_bed(state.fields.host_bed, grid, params);
state.fields.c = step_oxygen_pde(grid, o2map, state.fields.host_bed, params);
state.fields.v = step_vegf_pde(state.fields.v, state.fields.c, grid, vegfmap, params);

cells = update_cell_states(state.cells, state.fields.c, params);
cells = apply_apoptosis(cells, params);
state.counts.died = state.counts.died + nnz(cells.state == 3 & state.cells.state ~= 3);   % cumulative event counts
n = numel(cells.state);
cells = divide_cells(cells, params);
state.counts.born = state.counts.born + numel(cells.state) - n;
n = numel(cells.state);
[cells, lost] = lyse_necrotic_cells(cells, params);
state.counts.removed = state.counts.removed + n - numel(cells.state);
cells.pos = apply_tissue_flow(cells.pos, lost, project_cells_to_grid(cells, params).phi_total, params);
[cells.pos, cells.sigma] = compute_solid_stress(cells.pos, cells.radius, params);
project_cells_to_grid(cells, params);                 % fail fast: a step that moves a cell out of the domain fails itself, so no runner commits it
state.cells = cells;

state.t = state.t + params.time.dt_bio;
state.step = state.step + 1;
end
