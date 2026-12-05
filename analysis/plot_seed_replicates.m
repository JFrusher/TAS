function plot_seed_replicates(obs, labels, gate, out_png)
%% ========================================================================
% FILE:         analysis/plot_seed_replicates.m
% ROLE:         Figure for seed replicates at one parameter set: D(t) with dormant windows, and window durations with mean and 95 % CI.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — visualization (Gate 1 criteria: SPEC §6, params.gate)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/summarize_run.m (obs), analysis/seed_stats.m
%   - Downstream Callers:analysis/build_decision_evidence.m
%   - Coupled Modules:   analysis/export_figure.m
%   - Verification Test: tests/unit/test_decision_stats.m
%
% INPUTS:       obs — struct array from summarize_run; labels — cell of run labels; gate — params.gate; out_png — path
% OUTPUTS:      out_png (300 dpi) and the matching .pdf
% ========================================================================
oi = [0 114 178; 230 159 0; 0 158 115; 204 121 167; 86 180 233; 213 94 0; 0 0 0] / 255;
f = figure('visible', 'off', 'position', [0 0 1400 520]);
subplot(1, 2, 1); hold on;
tmax = max(arrayfun(@(o) o.t(end), obs));
hb = patch([0 tmax tmax 0], gate.D_band_mm([1 1 2 2]), [0.9 0.9 0.9], 'edgecolor', 'none');
h = zeros(1, numel(obs));
for k = 1:numel(obs)
    c = oi(mod(k - 1, 7) + 1, :);
    h(k) = plot(obs(k).t, obs(k).D, '-', 'color', c, 'linewidth', 1.2);
    w = obs(k).window;
    if w.duration_h > 0
        m = obs(k).t >= w.t_start_h & obs(k).t <= w.t_end_h;
        plot(obs(k).t(m), obs(k).D(m), '-', 'color', c, 'linewidth', 4);
    end
end
xlabel('t [h]'); ylabel('D = 2 R_{eff} [mm]'); grid on; box on;
title('diameter; thick: dormant window (grey: 1-2 mm band)');
legend([h hb], [labels, {'1-2 mm band'}], 'location', 'northwest');
subplot(1, 2, 2); hold on;
d = arrayfun(@(o) o.window.duration_h, obs);
for k = 1:numel(obs)
    mk = 'o'; if obs(k).censored, mk = '^'; end
    plot(1 + 0.08 * (k - (numel(obs) + 1) / 2), d(k), mk, 'color', oi(mod(k - 1, 7) + 1, :), 'markerfacecolor', oi(mod(k - 1, 7) + 1, :), 'markersize', 9);
end
ref = [obs.dx] == obs(1).dx;                              % CI over runs on the first run's grid only (a refined grid is shown, not pooled)
s = seed_stats(d(ref));
if s.n > 1, set(errorbar(1.4, s.mean, s.mean - s.ci(1), s.ci(2) - s.mean), 'color', 'k', 'linewidth', 1.5); plot(1.4, s.mean, 'ks', 'markerfacecolor', 'k'); end
plot([0.5 1.7], gate.min_dormant_h * [1 1], 'k--');
xlim([0.5 1.7]); ylim([0.75 * gate.min_dormant_h, max([d, s.ci(2)]) * 1.1]); set(gca, 'xtick', []); ylabel('dormant window [h]'); grid on; box on;
title(sprintf('dx %g mm, n = %d: mean %.0f h, 95%% CI [%.0f, %.0f] (dashed: %g h minimum; \\Delta = censored)', obs(1).dx, s.n, s.mean, s.ci(1), s.ci(2), gate.min_dormant_h));
export_figure(f, out_png);
end
