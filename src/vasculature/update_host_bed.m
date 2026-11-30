function host_bed = update_host_bed(host_bed, grid)
%% ========================================================================
% FILE:         src/vasculature/update_host_bed.m
% ROLE:         Permanently remove the host capillary bed from every grid cell a tumor cell occupies.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Holash1999] Holash et al. (1999). Science 284(5422):1994-1998.
%                DOI: 10.1126/science.284.5422.1994 | Used for: host vessels inside a growing tumor regress
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/project_cells_to_grid.m (grid.phi_total)
%   - Downstream Callers:src/engine/init_simulation_state.m, src/engine/step_simulation.m
%   - Coupled Modules:   src/pde/step_oxygen_pde.m (reads host_bed)
%   - Verification Test: tests/unit/test_update_host_bed.m, tests/science/test_krogh_diffusion_limit.m
%
% INPUTS:       host_bed [Ny x Nx] in {0,1}; grid.phi_total [Ny x Nx] cell area fraction [-]
% OUTPUTS:      host_bed [Ny x Nx] in {0,1}, monotonically non-increasing in time
% ASSUMPTIONS:  Regression is immediate and irreversible. A per-step "cell centre present"
%               mask leaked: lysis voids and sub-grid packing gaps left ~20% of core grid
%               cells empty, re-enabling host O2 supply inside the tumor.
% ========================================================================
host_bed(grid.phi_total > 0) = 0;   % Ref: [Holash1999] — co-opted host vessels regress
end
