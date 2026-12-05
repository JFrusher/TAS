function b = compute_birth_death_balance(cells, params)
%% ========================================================================
% FILE:         analysis/compute_birth_death_balance.m
% ROLE:         Estimate the birth and death rates of one snapshot's cell population.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Greenspan1972] Greenspan, H. P. (1972). "Models for the growth of a solid tumor by diffusion."
%                Stud. Appl. Math. 51(4), 317-340. DOI: 10.1002/sapm1972514317
%                | Used for: plateau as a balance of rim proliferation and core volume loss
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   results/runs/<id>/snapshots.mat (snapshots(k).cells); config/default_params.m
%   - Downstream Callers:analysis/build_review_evidence.m
%   - Coupled Modules:   src/abm/update_cell_states.m (age advances only in state 1),
%                        src/abm/divide_cells.m (division at age T_cycle, ages reset to 0),
%                        src/abm/lyse_necrotic_cells.m (radius decays at k_lys/2, removed below r_min_frac)
%   - Verification Test: tests/unit/test_review_evidence.m
%
% INPUTS:       cells (state 1/2/3, age [h]); params.abm.{T_cycle [h], k_lys [1/h], r_min_frac [-]}
% OUTPUTS:      b.tau_clear_h — time a necrotic cell takes to be removed [h]
%               b.deaths_per_h — N_nec / tau_clear (steady necrotic pool)
%               b.births_naive_per_h — N_prolif / T_cycle
%               b.births_per_h — (N_prolif - deaths * mean necrotic age) / T_cycle
%               b.age_nec_h — mean cycle age carried into death [h]
% ASSUMPTIONS:  Statistically steady population. Proliferating cell-hours accrue at N_prolif per hour;
%               each division uses T_cycle of them, and a cell that dies takes its accrued age with it.
%               Necrotic cells keep their age, and every one stays tau_clear, so the mean necrotic age is
%               the mean age at death.
% ========================================================================
a = params.abm;
b.tau_clear_h = 2 * log(1 / a.r_min_frac) / a.k_lys;      % r = r_cell exp(-k_lys t / 2) reaches r_min_frac r_cell
nP = nnz(cells.state == 1); nN = nnz(cells.state == 3);
b.age_nec_h = mean(cells.age(cells.state == 3));
b.deaths_per_h = nN / b.tau_clear_h;
b.births_naive_per_h = nP / a.T_cycle;
b.births_per_h = (nP - b.deaths_per_h * b.age_nec_h) / a.T_cycle;
end
