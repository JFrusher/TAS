function plot_run_comparison(series, labels, out_dir)
%% ========================================================================
% FILE:         analysis/plot_run_comparison.m
% ROLE:         Plot cross-run comparison figures: diameter, growth rate and edge shape over time.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — visualization (observables from src/metrics/compute_shape_metrics.m)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/load_run_series.m, src/metrics/compute_shape_metrics.m
%   - Downstream Callers:analysis/build_report_pack.m
%   - Coupled Modules:   analysis/export_figure.m
%   - Verification Test: tests/unit/test_report_pack.m
%
% INPUTS:       series — struct array from load_run_series plus .params (the run's recorded params),
%               runs with at least two diameter points;
%               labels — cellstr, one per series; out_dir — folder for the figures
% OUTPUTS:      out_dir/comparison_growth.{png,pdf}, out_dir/comparison_shape.{png,pdf}
% ASSUMPTIONS:  Shape panel uses runs with at least two snapshots. Colours cycle through the
%               8-colour Okabe-Ito set plus line styles: 32 distinct styles, which then repeat.
% ========================================================================
oi = [0 114 178; 230 159 0; 0 158 115; 204 121 167; 86 180 233; 213 94 0; 240 228 66; 0 0 0] / 255;
ls = {'-', '--', ':', '-.'};
sty = cell(1, numel(series));
for k = 1:numel(series)
    sty{k} = {'color', oi(mod(k - 1, 8) + 1, :), 'linestyle', ls{mod(floor((k - 1) / 8), 4) + 1}, 'linewidth', 1.8};   % shortcut: styles repeat after 32 runs (35 runs crashed records 29-31); plot a subset if this gets unreadable
end
f = figure('visible', 'off', 'position', [0 0 1400 520]);
subplot(1, 2, 1); hold on;
tmax = max(arrayfun(@(s) max(s.t), series));
hb = patch([0 tmax tmax 0], [1 1 2 2], [0.9 0.9 0.9], 'edgecolor', 'none');
h = zeros(1, numel(series));
for k = 1:numel(series), h(k) = plot(series(k).t, series(k).D, sty{k}{:}); end
xlabel('t [h]'); ylabel('D = 2 R_{eff} [mm]'); title('diameter (grey: Gate 1 band 1-2 mm)'); grid on; box on;
legend([h hb], [labels, {'Gate 1 band'}], 'location', 'northwest');
subplot(1, 2, 2); hold on;
for k = 1:numel(series)
    t = series(k).t; dR = 1e3 * diff(series(k).D / 2) ./ diff(t);
    w = min(5, numel(dR) - 1);
    if w >= 2, dR = movmean(dR, w); end
    plot(t(2:end), dR, sty{k}{:});
end
plot([0 tmax], [0.2 0.2], 'k--'); plot([0 tmax], -[0.2 0.2], 'k--');
xlabel('t [h]'); ylabel('dR_{eff}/dt [\mum/h]'); title('growth rate (dashed: \pm0.2 \mum/h dormancy limit)'); grid on; box on;
export_figure(f, fullfile(out_dir, 'comparison_growth.png'));

f = figure('visible', 'off', 'position', [0 0 1400 520]);
use = find(arrayfun(@(s) numel(s.snapshots) >= 2, series));
for j = 1:numel(use)
    s = series(use(j)); k = use(j);
    M = arrayfun(@(x) compute_shape_metrics(x.cells, x.c, s.params), s.snapshots);
    subplot(1, 2, 1); hold on; plot([s.snapshots.t], [M.roughness], sty{k}{:});
    subplot(1, 2, 2); hold on; plot([s.snapshots.t], 1e3 * [M.cavity_radius], sty{k}{:});
end
subplot(1, 2, 1); xlabel('t [h]'); ylabel('std(R_{edge}) / mean [-]'); title('edge roughness (round disk noise floor ~0.02)'); grid on; box on;
if ~isempty(use), legend(labels(use), 'location', 'northwest'); end
subplot(1, 2, 2); xlabel('t [h]'); ylabel('cavity radius [\mum]'); title('central cavity (1st pct of cell radius)'); grid on; box on;
export_figure(f, fullfile(out_dir, 'comparison_shape.png'));
end
