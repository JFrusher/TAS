function plot_edge_modes(series, labels, out_png)
%% ========================================================================
% FILE:         analysis/plot_edge_modes.m
% ROLE:         Plot edge-mode growth across runs: mode amplitudes over time, dominant mode, and the spectrum at a common time.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — visualization (observable from src/metrics/compute_edge_modes.m)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/load_run_series.m (snapshots), src/metrics/compute_edge_modes.m
%   - Downstream Callers:analysis/build_report_pack.m
%   - Coupled Modules:   analysis/export_figure.m, analysis/plot_run_comparison.m
%   - Verification Test: tests/unit/test_report_pack.m
%
% INPUTS:       series — struct array with .snapshots (>= 2 each); labels — cellstr; out_png
% OUTPUTS:      out_png (300 dpi) + PDF
% ASSUMPTIONS:  Spectrum panel uses, per run, the snapshot nearest the latest time all runs reach.
% ========================================================================
oi = [0 114 178; 230 159 0; 0 158 115; 204 121 167; 86 180 233; 213 94 0; 240 228 66; 0 0 0] / 255;
n = numel(series);
tc = min(arrayfun(@(s) max([s.snapshots.t]), series));
f = figure('visible', 'off', 'position', [0 0 1500 460]);
for k = 1:n
    sn = series(k).snapshots; t = [sn.t];
    A = zeros(12, numel(sn)); ld = zeros(1, numel(sn));
    for i = 1:numel(sn), [A(:, i), ld(i)] = compute_edge_modes(sn(i).cells, 12); end
    c = oi(mod(k - 1, 8) + 1, :);
    subplot(1, 3, 1); hold on;
    semilogy(t, A(5, :), '-o', 'color', c, 'markersize', 3, 'linewidth', 1.8);
    semilogy(t, A(10, :), ':', 'color', c, 'linewidth', 1.5);
    subplot(1, 3, 2); hold on; plot(t, ld, '-o', 'color', c, 'markersize', 4, 'linewidth', 1.8);
    [~, i] = min(abs(t - tc));
    subplot(1, 3, 3); hold on; plot(2:12, A(2:12, i), '-o', 'color', c, 'markersize', 4, 'linewidth', 1.8);
end
subplot(1, 3, 1); set(gca, 'yscale', 'log'); xlabel('t [h]'); ylabel('relative amplitude [-]'); grid on; box on;
title('mode l = 5 (solid) and l = 10 (dotted)');
subplot(1, 3, 2); xlabel('t [h]'); ylabel('dominant mode l (l \geq 2)'); grid on; box on; title('dominant edge mode');
legend(labels, 'location', 'northwest');
subplot(1, 3, 3); xlabel('mode l'); ylabel('relative amplitude [-]'); grid on; box on;
title(sprintf('spectrum near t = %g h', tc));
export_figure(f, out_png);
end
