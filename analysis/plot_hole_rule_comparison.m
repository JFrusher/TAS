function ev = plot_hole_rule_comparison(hA, hB, labels, out_png)
%% ========================================================================
% FILE:         analysis/plot_hole_rule_comparison.m
% ROLE:         Figure and numbers comparing two runs' per-step histories: diameter, hole area and necrotic count (tissue-flow hole rule).
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — visualization of recorded observables (runs 28, 29)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/metrics/compute_growth_metrics.m (history: R_eff, A_closed, A_enclosed, N_nec)
%   - Downstream Callers:analysis/build_decision_evidence.m
%   - Coupled Modules:   analysis/export_figure.m, analysis/plot_void_collapse.m
%   - Verification Test: tests/unit/test_decision_stats.m
%
% INPUTS:       hA, hB — per-step history struct arrays; labels — {label A, label B}; out_png — path
% OUTPUTS:      ev(k) for each run: max_void_drop_mm2 (largest one-step decrease of hole area A_enclosed - A_closed),
%               max_nec_gain_12h (largest necrotic gain over any 12 h window), hole_end_mm2, D_end_mm.
%               out_png (300 dpi) and .pdf.
% ========================================================================
H = {hA, hB}; col = [0 114 178; 213 94 0] / 255;
f = figure('visible', 'off', 'position', [0 0 1500 450]);
for k = 1:2
    h = H{k}; t = [h.t]; hole = [h.A_enclosed] - [h.A_closed]; nec = [h.N_nec];
    w = round(12 / (t(2) - t(1)));                               % samples per 12 h
    gain = nec(1 + w:end) - nec(1:end - w);
    ev(k) = struct('label', labels{k}, 'max_void_drop_mm2', max([0, -diff(hole)]), 'max_nec_gain_12h', max([0, gain]), ...
                   'hole_end_mm2', hole(end), 'D_end_mm', 2 * h(end).R_eff); %#ok<AGROW>
    subplot(1, 3, 1); hold on; plot(t, 2 * [h.R_eff], 'color', col(k, :), 'linewidth', 1.8);
    subplot(1, 3, 2); hold on; plot(t, hole, 'color', col(k, :), 'linewidth', 1.8);
    subplot(1, 3, 3); hold on; plot(t, nec, 'color', col(k, :), 'linewidth', 1.8);
end
subplot(1, 3, 1); xlabel('t [h]'); ylabel('D = 2 R_{eff} [mm]'); grid on; box on; legend(labels, 'location', 'northwest'); title('diameter');
subplot(1, 3, 2); xlabel('t [h]'); ylabel('hole area A_{enclosed} - A_{closed} [mm^2]'); grid on; box on;
title(sprintf('largest one-step hole loss: %.2f vs %.2f mm^2', ev(1).max_void_drop_mm2, ev(2).max_void_drop_mm2));
subplot(1, 3, 3); xlabel('t [h]'); ylabel('necrotic cells [-]'); grid on; box on;
title(sprintf('largest 12 h necrotic gain: %d vs %d', ev(1).max_nec_gain_12h, ev(2).max_nec_gain_12h));
export_figure(f, out_png);
end
