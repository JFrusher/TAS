function plot_gamma_dose_response(obs, labels, out_png)
%% ========================================================================
% FILE:         analysis/plot_gamma_dose_response.m
% ROLE:         Figure: dormant-window length and instability onset against surface tension gamma, per seed, with mean and 95 % CI per level.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — visualization (gamma: [Greenspan1976] form, docs/PARAMETER_TABLE.md)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/summarize_run.m (obs), analysis/seed_stats.m
%   - Downstream Callers:analysis/build_decision_evidence.m
%   - Coupled Modules:   analysis/export_figure.m
%   - Verification Test: tests/unit/test_decision_stats.m
%
% INPUTS:       obs — struct array from summarize_run; labels — run labels; out_png — path
% OUTPUTS:      out_png (300 dpi) and .pdf. Triangles: censored (window open, or no onset, at the end of the run).
% ========================================================================
g = [obs.gamma]; lv = unique(g); x = arrayfun(@(v) find(lv == v), g);
f = figure('visible', 'off', 'position', [0 0 1400 520]);
ys = {arrayfun(@(o) o.window.duration_h, obs), [obs.onset_h]};
cens = {[obs.censored], isnan([obs.onset_h])};
yl = {'longest dormant window [h]', 'instability onset (max_l A_l > 0.1) [h]'};
for j = 1:2
    subplot(1, 2, j); hold on;
    y = ys{j}; y(cens{j} & isnan(y)) = arrayfun(@(o) o.t(end), obs(cens{j} & isnan(y)));   % no onset: plotted at the run end
    for k = 1:numel(obs)
        mk = 'o'; if cens{j}(k), mk = '^'; end
        plot(x(k) + 0.06 * (obs(k).seed - 2), y(k), mk, 'color', [0 114 178] / 255, 'markerfacecolor', [0 114 178] / 255, 'markersize', 8);
        text(x(k) + 0.06 * (obs(k).seed - 2) + 0.05, y(k), labels{k}, 'fontsize', 9);
    end
    for i = 1:numel(lv)
        s = seed_stats(y(x == i));
        if s.n > 1, set(errorbar(i + 0.3, s.mean, s.mean - s.ci(1), s.ci(2) - s.mean), 'color', 'k', 'linewidth', 1.5); plot(i + 0.3, s.mean, 'ks', 'markerfacecolor', 'k'); end
    end
    set(gca, 'xtick', 1:numel(lv), 'xticklabel', arrayfun(@(v) sprintf('%g', v), lv, 'uniformoutput', false));
    xlim([0.5 numel(lv) + 0.6]); xlabel('\gamma [mm^3/h]'); ylabel(yl{j}); grid on; box on;
end
subplot(1, 2, 1); title('per seed (labels), black: mean \pm 95% CI; \Delta: censored at run end');
export_figure(f, out_png);
end
