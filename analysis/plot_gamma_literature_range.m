function plot_gamma_literature_range(gamma_tested, gamma_gate_min, gamma_max, lit, out_png)
%% ========================================================================
% FILE:         analysis/plot_gamma_literature_range.m
% ROLE:         Figure: where tested gamma values, the Gate 1 minimum, the explicit-step bound and literature-derived values lie on one axis.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Mombach2005] Mombach et al. (2005). Physica A 352(2-4):525-534. DOI: 10.1016/j.physa.2005.02.008
%                | Used for: measured eta/sigma, mapped to gamma = (sigma/eta) R^2/6 (docs/LITERATURE_NOTES.md)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/build_decision_evidence.m (values), src/abm/apply_tissue_flow.m (bound formula)
%   - Downstream Callers:analysis/build_decision_evidence.m
%   - Coupled Modules:   analysis/export_figure.m
%   - Verification Test: tests/unit/test_decision_stats.m
%
% INPUTS:       gamma_tested [mm^3/h] (> 0); gamma_gate_min, gamma_max [mm^3/h]; lit — struct array (name, gamma); out_png
% OUTPUTS:      out_png (300 dpi) and .pdf
% ========================================================================
f = figure('visible', 'off', 'position', [0 0 1200 380]); hold on;
patch([gamma_gate_min gamma_max gamma_max gamma_gate_min], [0.5 0.5 3.5 3.5], [0.85 0.93 0.85], 'edgecolor', 'none');
plot(gamma_tested, ones(size(gamma_tested)), 'o', 'color', [0 114 178] / 255, 'markerfacecolor', [0 114 178] / 255, 'markersize', 9);
plot(gamma_max * [1 1], [0.5 3.5], 'r-', 'linewidth', 2);
plot(gamma_gate_min * [1 1], [0.5 3.5], 'k--', 'linewidth', 1.5);
for k = 1:numel(lit)
    plot(lit(k).gamma, 2 + 0.5 * (k - 1), 'd', 'color', [213 94 0] / 255, 'markerfacecolor', [213 94 0] / 255, 'markersize', 9);
    text(lit(k).gamma * 1.15, 2 + 0.5 * (k - 1), lit(k).name, 'fontsize', 10);
end
set(gca, 'xscale', 'log', 'ytick', [1 2], 'yticklabel', {'tested runs', 'literature [Mombach2005]'});
ylim([0.5 3.5]); xlim([1e-5 3e-2]); xlabel('\gamma [mm^3/h]'); grid on; box on;
title(sprintf('green: sweep range; dashed: smallest \\gamma with a 200 h window (%g); red: explicit-step bound (%.2g)', gamma_gate_min, gamma_max));
export_figure(f, out_png);
end
