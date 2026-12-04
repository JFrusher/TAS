function ev = plot_boom_bust(H, labels, wave_cells, drop_frac, out_png)
%% ========================================================================
% FILE:         analysis/plot_boom_bust.m
% ROLE:         Figure and event times of the boom-bust cycle (perfusion loss, necrosis wave, cell-count crash) in angiogenesis runs.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — visualization of recorded observables (runs 43-45, decision D13). Mechanism: docs/LITERATURE_NOTES.md 2026-12-02
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/metrics/compute_growth_metrics.m (history: N_prolif, N_hyp, N_nec, N_perfused_sprout_segments)
%   - Downstream Callers:analysis/build_decision_evidence.m, analysis/evidence_baseline_boom_bust.m (runs 52-56)
%   - Coupled Modules:   analysis/export_figure.m, analysis/plot_angio_switch.m
%   - Verification Test: tests/unit/test_decision_stats.m
%
% INPUTS:       H — 1 x n cell array of history struct arrays; labels — 1 x n; wave_cells [cells] — necrosis wave =
%               N_nec gain above this between consecutive samples; drop_frac [-] — bust = consecutive samples whose
%               total cells each fall by more than this fraction (grouped into one bust); out_png — path
% OUTPUTS:      ev(k): wave_h (onset of each wave: first of consecutive rising samples), bust_h (first falling sample of each bust), bust_loss (fraction
%               of cells lost over the bust), lag_h (bust start minus the onset of the last wave before it; NaN if
%               none);
%               out_png (300 dpi) and .pdf.
% ========================================================================
n = numel(H); col = [0 114 178; 213 94 0; 0 158 115] / 255;
nc = min(n, 3); nb = ceil(n / nc);                                   % seeds wrap after 3 columns, so 5 seeds stay legible
f = figure('visible', 'off', 'position', [0 0 500 * nc, 800 * nb]);
ev = struct('wave_h', cell(1, n), 'bust_h', cell(1, n), 'bust_loss', cell(1, n), 'lag_h', cell(1, n));
for k = 1:n
    h = H{k}(:)'; t = [h.t]; c = arrayfun(@(x) x.N_prolif + x.N_hyp + x.N_nec, h); nn = [h.N_nec];
    up = [false, diff(nn) > wave_cells]; wv = t(up & ~[false, up(1:end - 1)]);   % wave onset: first rising sample of each wave
    fall = [false, c(2:end) < (1 - drop_frac) * c(1:end - 1)];
    s = find(fall & ~[false, fall(1:end - 1)]); e = find(fall & ~[fall(2:end), false]);   % first and last falling sample
    ev(k).wave_h = wv; ev(k).bust_h = t(s); ev(k).bust_loss = 1 - c(e) ./ c(s - 1);
    ev(k).lag_h = arrayfun(@(b) b - max([-Inf, wv(wv < b)]), t(s)); ev(k).lag_h(isinf(ev(k).lag_h)) = NaN;
    rows = {c / 1000, nn / 1000, [h.N_perfused_sprout_segments]};
    yl = {'cells [10^3]', 'necrotic cells [10^3]', 'perfused sprout segments [-]'};
    for r = 1:3
        subplot(3 * nb, nc, ((ceil(k / nc) - 1) * 3 + r - 1) * nc + mod(k - 1, nc) + 1); hold on;   % seed k, row r (n <= 3: (r-1)*n + k)
        plot(t, rows{r}, 'color', col(r, :), 'linewidth', 1.5);
        yr = ylim; for w = wv, plot([w w], yr, ':', 'color', [0.4 0.4 0.4]); end
        if r == 1, plot(t(s - 1), c(s - 1) / 1000, 'v', 'color', col(1, :), 'markerfacecolor', col(1, :)); title(labels{k}); end
        xlabel('t [h]'); ylabel(yl{r}); grid on; box on;
    end
end
export_figure(f, out_png);
end
