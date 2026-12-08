function cells = apply_apoptosis(cells, params)
%% ========================================================================
% FILE:         src/abm/apply_apoptosis.m
% ROLE:         Kill viable (proliferating or quiescent) cells at the constant apoptosis rate k_apo; the dead join the lysis path.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Holmgren1995] Holmgren, L., O'Reilly, M. S. & Folkman, J. (1995). "Dormancy of micrometastases: balanced
%                proliferation and apoptosis in the presence of angiogenesis suppression." Nat. Med., 1(2), 149-153.
%                DOI: 10.1038/nm0295-149 | Used for: apoptosis of viable tumour cells as a loss term in dormancy
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/update_cell_states.m (states), config/default_params.m (abm.k_apo)
%   - Downstream Callers:src/engine/step_simulation.m
%   - Coupled Modules:   src/abm/lyse_necrotic_cells.m (apoptotic cells dissolve as state 3 at k_lys)
%   - Verification Test: tests/unit/test_apply_apoptosis.m, tests/science/test_apoptosis_decay.m
%
% INPUTS:       cells; params.abm.k_apo [1/h]; params.time.dt_bio [h]
% OUTPUTS:      cells with apoptotic cells set to state 3 (hyp_time and age untouched)
% ASSUMPTIONS:  Constant per-cell hazard: P(death in dt) = 1 - exp(-k_apo*dt). k_apo = 0 switches the mechanism
%               off and draws no random numbers, so the RNG stream (and the trajectory) is unchanged.
%               Apoptotic and necrotic debris share one clearance rate k_lys.
% PARAMETERS & UNITS:
%   - k_apo: apoptosis rate of viable cells [1/h] [Assumed — Phase Sweep Range; RESEARCH_PLAN 6.1]
% ========================================================================
k = params.abm.k_apo;
if k == 0
    return;
end
alive = find(cells.state ~= 3);
die = alive(rand(numel(alive), 1) < 1 - exp(-k * params.time.dt_bio));   % Ref: [Holmgren1995] — apoptotic loss
cells.state(die) = 3;
end
