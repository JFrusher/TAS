function m = compute_growth_metrics(state, params)
%% ========================================================================
% FILE:         src/metrics/compute_growth_metrics.m
% ROLE:         Extract scalar growth observables (cell counts, footprint radius, hypoxic fraction) from a state.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — pure observable extraction (SPEC section 5)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/project_cells_to_grid.m, src/abm/compute_tumor_masks.m, state from src/engine/*
%   - Downstream Callers:src/engine/run_single_simulation.m; Phase 3 classify_switch_regime.m
%   - Coupled Modules:   none
%   - Verification Test: tests/test_krogh_diffusion_limit.m
%
% INPUTS:       state; params.domain
% OUTPUTS:      m.t [h], N_prolif, N_hyp, N_nec [-], R_eff [mm], hypoxic_fraction [-]
% ASSUMPTIONS:  R_eff = sqrt(A/pi), A = enclosed tumor area from compute_tumor_masks
%               (packing gaps bridged, interior holes filled), so a hollow tumor reports
%               its outer size.
% ========================================================================
grid = project_cells_to_grid(state.cells, params);
s = state.cells.state;
m.t = state.t;
m.N_prolif = nnz(s == 1);
m.N_hyp = nnz(s == 2);
m.N_nec = nnz(s == 3);
[~, enclosed] = compute_tumor_masks(grid.phi_total);
m.R_eff = sqrt(nnz(enclosed) * params.domain.dx * params.domain.dy / pi);
m.hypoxic_fraction = m.N_hyp / max(m.N_prolif + m.N_hyp, 1);
end
