function host_bed = update_host_bed(host_bed, grid, params)
%% ========================================================================
% FILE:         src/vasculature/update_host_bed.m
% ROLE:         Regress the host capillary bed at rate k_reg in every grid cell the tumour footprint covers.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Holash1999] Holash et al. (1999). Science 284(5422):1994-1998.
%                DOI: 10.1126/science.284.5422.1994 | Used for: co-opted host vessels inside a growing tumor regress
%                (qualitative; the rate k_reg = 1/(7 d) is [Assumed — Phase Sweep Range])
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/project_cells_to_grid.m (grid.phi_total), src/abm/compute_tumor_masks.m
%   - Downstream Callers:src/engine/init_simulation_state.m, src/engine/step_simulation.m
%   - Coupled Modules:   src/pde/step_oxygen_pde.m (reads host_bed)
%   - Verification Test: tests/unit/test_update_host_bed.m, tests/science/test_krogh_diffusion_limit.m
%
% INPUTS:       host_bed [Ny x Nx] in [0,1]; grid.phi_total [Ny x Nx] cell area fraction [-]; params (mask closing,
%               pde.k_reg [1/h], time.dt_bio [h])
% OUTPUTS:      host_bed [Ny x Nx] in [0,1], monotonically non-increasing in time
% ASSUMPTIONS:  Co-option then regression (2026-12-02): covered bed decays as exp(-k_reg*dt) per step, so a
%               co-opted capillary supplies O2 for ~1/k_reg before it regresses; k_reg = Inf is the earlier
%               immediate rule. The bed under the initial spheroid gets one dt of decay at init.
%               Regression is irreversible, over the closed tissue footprint
%               (occupancy with packing gaps bridged), not just pixels holding a cell centre:
%               at dx = 10 um only 44 % of tumor pixels hold a centre and 7.6 % of host bed
%               survived inside the tumor at 24 h (2.9 % at dx = 20 um), a resolution-dependent
%               O2 leak that confounds grid refinement.
% ========================================================================
closed = compute_tumor_masks(grid.phi_total, params);
host_bed(closed) = host_bed(closed) * exp(-params.pde.k_reg * params.time.dt_bio);   % Ref: [Holash1999] — co-opted host vessels regress under the tissue footprint
end
