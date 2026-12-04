function M = plot_phase_diagram(pts, xf, yf, xlab, ylab, out_png)
%% ========================================================================
% FILE:         analysis/plot_phase_diagram.m
% ROLE:         Regime map over two sweep axes: majority regime per grid point, with seed agreement.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — figure of classify_switch_regime labels (docs/RESEARCH_PLAN.md 4.4)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/collect_sweep_results.m
%   - Downstream Callers:researcher / report figure scripts
%   - Coupled Modules:   analysis/plot_scaling_collapse.m, analysis/export_figure.m
%   - Verification Test: tests/unit/test_plot_phase_diagram.m
%
% INPUTS:       pts — from collect_sweep_results; xf, yf — function handles pts(k) -> axis value
%               (e.g. @(p) p.gap_mm / p.groups.ell_V); xlab, ylab — axis labels with units; out_png — path
% OUTPUTS:      M — struct array per grid point: x, y, n (seeds), label (majority), agree (fraction with the
%               majority); the figure (log axes when every value is positive; marker colour = regime,
%               marker size = agreement, text = n)
% ASSUMPTIONS:  Points with equal (x, y) are seeds of one grid point. Ties go to the first label in the
%               classifier's order. Colours: Okabe–Ito (colourblind-safe).
% ========================================================================
labs = {'DORMANT_PLATEAU', 'AVASCULAR_RESTART', 'ABORTED_OSCILLATORY', 'VASCULAR_BREAKOUT'};
col = [0 114 178; 153 153 153; 230 159 0; 213 94 0] / 255;
x = arrayfun(xf, pts); y = arrayfun(yf, pts);
lab = arrayfun(@(p) find(strcmp(labs, p.regime.label)), pts);
[xy, ~, grp] = unique([x(:), y(:)], 'rows');
M = struct('x', num2cell(xy(:, 1)'), 'y', num2cell(xy(:, 2)'), 'n', 0, 'label', '', 'agree', 0);
f = figure('visible', 'off', 'position', [0 0 620 500]); hold on;
for i = 1:size(xy, 1)
    c = accumarray(lab(grp == i)', 1, [numel(labs) 1]);
    [m, j] = max(c);
    M(i).n = sum(c); M(i).label = labs{j}; M(i).agree = m / sum(c);
    plot(xy(i, 1), xy(i, 2), 's', 'markersize', 8 + 14 * M(i).agree, 'markerfacecolor', col(j, :), 'color', 'k');
    text(xy(i, 1), xy(i, 2), sprintf('%d', M(i).n), 'horizontalalignment', 'center', 'fontsize', 8);
end
for j = 1:numel(labs), h(j) = plot(NaN, NaN, 's', 'markerfacecolor', col(j, :), 'color', 'k'); end %#ok<AGROW>
legend(h, strrep(lower(labs), '_', ' '), 'location', 'bestoutside');
if all(x > 0), set(gca, 'xscale', 'log'); end
if all(y > 0), set(gca, 'yscale', 'log'); end
xlabel(xlab); ylabel(ylab); title('regime (majority over seeds; size = agreement)'); grid on; box on;
export_figure(f, out_png);
end
