function ev = plot_angio_switch(Hc, Ha, labels, t_ref, factor, out_png)
%% ========================================================================
% FILE:         analysis/plot_angio_switch.m
% ROLE:         Figure and restart times comparing angiogenesis runs with their matched-seed avascular controls.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — visualization of recorded observables (runs 40-45, decision D12)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/metrics/compute_growth_metrics.m (history: N_prolif, N_hyp, N_nec, N_perfused_sprout_segments)
%   - Downstream Callers:analysis/build_decision_evidence.m
%   - Coupled Modules:   analysis/export_figure.m
%   - Verification Test: tests/unit/test_decision_stats.m
%
% INPUTS:       Hc, Ha — 1 x n cell arrays of history struct arrays (control k and angiogenesis k share a seed);
%               labels — 1 x 2n {controls..., angiogenesis...}; t_ref [h] — plateau reference time; factor [-];
%               out_png — path
% OUTPUTS:      ev(k): restart_ctl_h, restart_ang_h — first t with total cells (N_prolif + N_hyp + N_nec) above
%               factor x the count at t_ref (Inf if never); out_png (300 dpi) and .pdf.
% ASSUMPTIONS:  Restart by cell count, not by the dormant-window end: in runs 43 and 45 growth resumes before the
%               window detector accepts a window, and D flickers when a bay seals (researcher decision 2026-12-02).
% ========================================================================
n = numel(Hc); col = [0 114 178; 213 94 0] / 255;
nc = min(n, 3); nb = ceil(n / nc);                                   % seeds wrap after 3 columns, so 5 seeds stay legible
sp = @(k, r) subplot(2 * nb, nc, ((ceil(k / nc) - 1) * 2 + r - 1) * nc + mod(k - 1, nc) + 1);   % seed k, row r (n <= 3: (r-1)*n + k)
f = figure('visible', 'off', 'position', [0 0 500 * nc, 700 * nb]);
ev = struct('restart_ctl_h', cell(1, n), 'restart_ang_h', cell(1, n));
for k = 1:n
    H = {Hc{k}, Ha{k}}; r = [Inf, Inf]; hl = zeros(1, 2);
    for j = 1:2
        h = H{j}; t = [h.t]; c = arrayfun(@(x) x.N_prolif + x.N_hyp + x.N_nec, h);
        ref = abs(t - t_ref) < 1e-9;
        if ~any(ref), error('plot_angio_switch:t_ref', 't_ref = %g h is not a history sample of %s.', t_ref, labels{(j - 1) * n + k}); end
        i = find(c > factor * c(ref), 1); if ~isempty(i), r(j) = t(i); end
        sp(k, 1); hold on; hl(j) = plot(t, c / 1000, 'color', col(j, :), 'linewidth', 1.8);
        if isfinite(r(j)), plot(r(j), c(i) / 1000, 'o', 'color', col(j, :), 'markerfacecolor', col(j, :)); end
        if j == 2, sp(k, 2); plot(t, [h.N_perfused_sprout_segments], 'color', col(j, :), 'linewidth', 1.2); end
    end
    ev(k).restart_ctl_h = r(1); ev(k).restart_ang_h = r(2);
    sp(k, 1); xlabel('t [h]'); ylabel('cells [10^3]'); grid on; box on; legend(hl, labels([k, n + k]), 'location', 'northwest');
    title(sprintf('restart %g h vs %g h', r(2), r(1)));
    sp(k, 2); xlabel('t [h]'); ylabel('perfused sprout segments [-]'); grid on; box on; title(labels{n + k});
end
export_figure(f, out_png);
end
