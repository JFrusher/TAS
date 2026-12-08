function [t_first, n_first] = first_perfused_sprout_inside(snapshots, params)
%% ========================================================================
% FILE:         analysis/first_perfused_sprout_inside.m
% ROLE:         Find the first snapshot at which a perfused sprout node lies inside the tumour's enclosed mask.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — observable for the switch test (docs/EXPERIMENT_LOG.md, baseline H4; earlier D12)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   results/runs/<id>/snapshots.mat (results.snapshots: t, cells, vessels; params)
%   - Downstream Callers:analysis/evidence_baseline_switch.m
%   - Coupled Modules:   src/abm/project_cells_to_grid.m, src/abm/compute_tumor_masks.m (enclosed mask, as the
%                        engine builds it), analysis/count_perfused_sprout_nodes_inside.m
%   - Verification Test: tests/unit/test_first_perfused_sprout_inside.m
%
% INPUTS:       snapshots — struct array in time order (t [h], cells, vessels); params — the run's params
% OUTPUTS:      t_first [h] — time of the first such snapshot, Inf if none; n_first — node count there (0 if none)
% ASSUMPTIONS:  Resolution is the snapshot interval (48 h in the recorded runs), so t_first is an upper bound
%               on the first entry.
% ========================================================================
t_first = Inf; n_first = 0;
for k = 1:numel(snapshots)
    s = snapshots(k);
    g = project_cells_to_grid(s.cells, params);
    [~, enclosed] = compute_tumor_masks(g.phi_total, params);
    n = count_perfused_sprout_nodes_inside(s.vessels, enclosed, params);
    if n > 0
        t_first = s.t; n_first = n;
        return;
    end
end
end
