function m = compute_growth_metrics(state, params)
%% ========================================================================
% FILE:         src/metrics/compute_growth_metrics.m
% ROLE:         Extract scalar growth observables (cell counts, footprint radius, hypoxic fraction) from a state.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — pure observable extraction (SPEC section 5)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/project_cells_to_grid.m, state from src/engine/*
%   - Downstream Callers:src/engine/run_single_simulation.m; Phase 3 classify_switch_regime.m
%   - Coupled Modules:   none
%   - Verification Test: tests/test_krogh_diffusion_limit.m
%
% INPUTS:       state; params.domain
% OUTPUTS:      m.t [h], N_prolif, N_hyp, N_nec [-], R_eff [mm], hypoxic_fraction [-]
% ASSUMPTIONS:  R_eff = sqrt(A/pi), A = enclosed tumor area: occupied grid cells, closed by
%               one 3x3 dilate/erode (bridges packing gaps), then with interior holes
%               (necrotic cavities) filled. Hollow tumors therefore report their outer size.
% ========================================================================
grid = project_cells_to_grid(state.cells, params);
s = state.cells.state;
m.t = state.t;
m.N_prolif = nnz(s == 1);
m.N_hyp = nnz(s == 2);
m.N_nec = nnz(s == 3);
m.R_eff = sqrt(nnz(enclosed_mask(grid.phi_total > 0)) * params.domain.dx * params.domain.dy / pi);
m.hypoxic_fraction = m.N_hyp / max(m.N_prolif + m.N_hyp, 1);
end

function m = enclosed_mask(occ)
k = ones(3);
closed = conv2(double(conv2(double(occ), k, 'same') > 0), k, 'same') == 9;  % morphological closing
ext = false(size(closed));
ext([1 end], :) = ~closed([1 end], :);
ext(:, [1 end]) = ~closed(:, [1 end]);
prev = -1;
while nnz(ext) ~= prev                                % flood the outside through 4-neighbours
    prev = nnz(ext);
    ext = ~closed & (ext | circshift(ext, 1, 1) | circshift(ext, -1, 1) | circshift(ext, 1, 2) | circshift(ext, -1, 2));
end
m = ~ext;
end
