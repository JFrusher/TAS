function fit = plot_scaling_collapse(pts, out_png)
%% ========================================================================
% FILE:         analysis/plot_scaling_collapse.m
% ROLE:         Figure of switch delay against the collapse variable X = Pi_VEGF*exp(−g/ell_V), with the fitted law.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — figure of the RESEARCH_PLAN 4.2 prediction
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/collect_sweep_results.m, analysis/fit_switch_collapse.m
%   - Downstream Callers:researcher / report figure scripts
%   - Coupled Modules:   analysis/plot_phase_diagram.m, analysis/export_figure.m
%   - Verification Test: tests/unit/test_plot_scaling_collapse.m
%
% INPUTS:       pts — from collect_sweep_results; out_png — path (a .pdf is written beside it)
% OUTPUTS:      fit — from fit_switch_collapse; the figure: left, dt against gap/ell_V (raw, coloured by Pi_VEGF);
%               right, dt against X on log axes with the fitted a/X + b. Runs that never restart are drawn
%               as open markers at the top edge (censored).
% ASSUMPTIONS:  Colours from viridis (colourblind-safe sequential, as plot_domain_fields); font size set by export_figure.
% ========================================================================
X = [pts.X_switch]; dt = [pts.dt_switch_h];
g = arrayfun(@(p) p.gap_mm / p.groups.ell_V, pts); Pi = arrayfun(@(p) p.groups.Pi_VEGF, pts);
fit = fit_switch_collapse(X, dt);
ok = isfinite(dt) & dt > 0; top = max(dt(ok)) * 1.5;
f = figure('visible', 'off', 'position', [0 0 1100 440]);
subplot(1, 2, 1); hold on;
scatter(g(ok), dt(ok), 40, log10(Pi(ok)), 'filled');
scatter(g(~ok), top * ones(1, nnz(~ok)), 40, 'k');
colormap(gca, viridis(256)); cb = colorbar; ylabel(cb, 'log_{10} \Pi_{VEGF}');
xlabel('gap g / \ell_V [-]'); ylabel('switch delay \Deltat_s [h]'); title('before collapse'); grid on; box on;
subplot(1, 2, 2); hold on;
loglog(X(ok), dt(ok), 'o', 'color', [0 114 178] / 255, 'markerfacecolor', [0 114 178] / 255);
xs = logspace(log10(min(X(ok))), log10(max(X(ok))), 100);
loglog(xs, fit.a ./ xs + fit.b, '-', 'color', [213 94 0] / 255, 'linewidth', 1.8);
set(gca, 'xscale', 'log', 'yscale', 'log');
xlabel('X = \Pi_{VEGF} e^{-g/\ell_V} [-]'); ylabel('switch delay \Deltat_s [h]');
title(sprintf('collapse: %.0f%% of variance removed (n = %d)', 100 * fit.quality, fit.n)); grid on; box on;
legend({'runs', sprintf('%.3g/X + %.3g h', fit.a, fit.b)}, 'location', 'northeast');
export_figure(f, out_png);
end
