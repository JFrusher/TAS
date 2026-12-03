function state = init_simulation_state(params)
%% ========================================================================
% FILE:         src/engine/init_simulation_state.m
% ROLE:         Seed the RNG and assemble the t = 0 state struct.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — orchestration
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   config/default_params.m, src/engine/set_sim_rng.m, src/abm/init_tumor_spheroid.m,
%                        src/vasculature/init_host_vessels.m, src/abm/project_cells_to_grid.m,
%                        src/vasculature/compute_vessel_source_map.m, src/vasculature/update_host_bed.m,
%                        src/pde/step_oxygen_pde.m
%   - Downstream Callers:src/engine/run_single_simulation.m, tests/test_seed_determinism.m
%   - Coupled Modules:   src/engine/step_simulation.m
%   - Verification Test: tests/test_seed_determinism.m
%
% INPUTS:       params
% OUTPUTS:      state (t [h], step, fields.c/v/sigma/host_bed, cells, vessels, counts = zero cumulative cell events) — SPEC section 3.2 + host_bed
% ASSUMPTIONS:  O2 starts at its quasi-steady solution; VEGF and stress start at zero.
% ========================================================================
set_sim_rng(params.seed);
state.t = 0;
state.step = 0;
state.counts = struct('born', 0, 'died', 0, 'removed', 0);   % cumulative cell events since t = 0
state.cells = init_tumor_spheroid(params);
state.vessels = init_host_vessels(params);
grid = project_cells_to_grid(state.cells, params);
state.fields.host_bed = update_host_bed(ones(params.domain.Ny, params.domain.Nx), grid, params);
state.fields.c = step_oxygen_pde(grid, compute_vessel_source_map(state.vessels, params, params.vasc.o2_map), state.fields.host_bed, params);
state.fields.v = zeros(params.domain.Ny, params.domain.Nx);
state.fields.sigma = grid.sigma;
end
