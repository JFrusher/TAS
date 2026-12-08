function c = predict_interior_oxygen(phi_viable, host_bed, params, half_width_mm)
%% ========================================================================
% FILE:         analysis/predict_interior_oxygen.m
% ROLE:         Predict O2 deep inside the tumour from the local supply-uptake balance, with diffusion neglected.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None for the result: docs/COOPTION_DORMANCY.md Eq. (1), solved for c, from the source and uptake terms of
%     src/pde/step_oxygen_pde.m (S_c = P_host h (c_b - c) after [Owen2009]; U_c = k phi_v + lambda h, SPEC 2.2A)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   recorded snapshots (host_bed; cells -> src/abm/project_cells_to_grid.m phi_viable)
%   - Downstream Callers:analysis/evidence_cooption_dormancy.m
%   - Coupled Modules:   src/pde/step_oxygen_pde.m, analysis/predict_core_onset.m (same balance at c = c_nec)
%   - Verification Test: tests/unit/test_predict_interior_oxygen.m
%
% INPUTS:       phi_viable, host_bed [Ny x Nx] [-]; params (pde.P_host, k_uptake_c, lambda_c_host [1/h],
%               domain.dx [mm]); half_width_mm — half-width of the square box phi_viable is averaged over [mm]
% OUTPUTS:      c [Ny x Nx] predicted O2 [-] (fraction of c_blood): P h / (k <phi_v> + (P + lambda) h)
% ASSUMPTIONS:  Valid only where the edge and the parents are many ell_O2 away and no sprouts supply O2.
%               Diffusion smooths uptake over ~ell_O2, so phi_viable enters box-averaged; host_bed varies
%               slowly and enters pointwise. The box is zero-padded at the domain edge.
% ========================================================================
q = params.pde;
w = round(half_width_mm / params.domain.dx);
phi = conv2(phi_viable, ones(2 * w + 1) / (2 * w + 1)^2, 'same');
c = q.P_host * host_bed ./ (q.k_uptake_c * phi + (q.P_host + q.lambda_c_host) * host_bed);   % Eq. (1)
end
