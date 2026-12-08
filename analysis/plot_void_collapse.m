function ev = plot_void_collapse(history, snaps, params, out_png)
%% ========================================================================
% FILE:         analysis/plot_void_collapse.m
% ROLE:         Figure and event numbers for a void-collapse event: per-step void and footprint area, anoxic and necrotic counts, masks before/after.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — visualization of recorded observables (run 28)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/metrics/compute_growth_metrics.m (history: A_closed, A_enclosed, N_anoxic, N_nec),
%                        src/abm/project_cells_to_grid.m, src/abm/compute_tumor_masks.m (snapshot masks)
%   - Downstream Callers:analysis/build_decision_evidence.m
%   - Coupled Modules:   analysis/export_figure.m
%   - Verification Test: tests/unit/test_decision_stats.m
%
% INPUTS:       history — per-step struct array; snaps — struct array (t, cells); params; out_png — path
% OUTPUTS:      ev.t_void [h] step of the largest void jump; ev.void_mm2 its void area; ev.void_next_mm2 one step
%               later; ev.dA_closed [-] relative footprint change over that step; ev.anoxic_before / ev.anoxic_peak
%               (peak within 12 h after); ev.t_anoxic_peak [h]; ev.dN_nec necrotic gain within 12 h after.
%               out_png (300 dpi) and .pdf.
% ========================================================================
t = [history.t]; void = [history.A_enclosed] - [history.A_closed]; Ac = [history.A_closed];
an = [history.N_anoxic]; nec = [history.N_nec];
[~, k] = max([0, diff(void)]);                                % step where the void jumps most
win = t > t(k) & t <= t(k) + 12;
ev = struct('t_void', t(k), 'void_mm2', void(k), 'void_next_mm2', void(min(k + 1, end)), ...
            'dA_closed', Ac(min(k + 1, end)) / Ac(k) - 1, 'anoxic_before', an(k), 'anoxic_peak', max(an(win)), ...
            't_anoxic_peak', t(find(win & an == max(an(win)), 1)), 'dN_nec', max(nec(win)) - nec(k));
f = figure('visible', 'off', 'position', [0 0 1500 900]);
z = t >= t(k) - 48 & t <= t(k) + 24;
subplot(2, 2, 1); [ax, h1, h2] = plotyy(t(z), void(z), t(z), Ac(z));
set(h1, 'linewidth', 1.8); set(h2, 'linewidth', 1.8); xlabel(ax(1), 't [h]');
ylabel(ax(1), 'enclosed void area [mm^2]'); ylabel(ax(2), 'closed footprint area [mm^2]'); grid on;
title(sprintf('void %.2f mm^2 at %g h -> %.2f one step later; footprint %+.1f %%', ev.void_mm2, ev.t_void, ev.void_next_mm2, 100 * ev.dA_closed));
subplot(2, 2, 2); hold on;
plot(t(z), an(z), '-', 'color', [213 94 0] / 255, 'linewidth', 1.8);
plot(t(z), nec(z), '-', 'color', [0 0 0], 'linewidth', 1.8);
yl = ylim; plot(ev.t_void * [1 1], yl, 'k:');
legend({'live cells with O_2 < c_{nec}', 'necrotic cells', 'void jump'}, 'location', 'northwest');
xlabel('t [h]'); ylabel('cells [-]'); grid on; box on;
title(sprintf('anoxic %d -> %d by %g h; necrotic +%d within 12 h', ev.anoxic_before, ev.anoxic_peak, ev.t_anoxic_peak, ev.dN_nec));
ts = [snaps.t]; pick = [find(ts <= ev.t_void, 1, 'last'), find(ts > ev.t_void, 1)];
d = params.domain; x = ((1:d.Nx) - 0.5) * d.dx;
for j = 1:numel(pick)
    g = project_cells_to_grid(snaps(pick(j)).cells, params); [cl, en] = compute_tumor_masks(g.phi_total, params);
    subplot(2, 2, 2 + j); imagesc(x, x, double(cl) + double(en)); axis image xy; caxis([0 2]);
    colormap(gca, [1 1 1; 0.90 0.62 0.00; 0.30 0.30 0.30]);
    title(sprintf('t = %g h: grey footprint, orange enclosed void', ts(pick(j)))); xlabel('x [mm]'); ylabel('y [mm]');
end
export_figure(f, out_png);
end
