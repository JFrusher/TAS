function plot_fix_identity(oA, oB, labels, t_first_shed, out_png)
%% ========================================================================
% FILE:         analysis/plot_fix_identity.m
% ROLE:         Figure: two runs with the same params and seed on different code commits; D(t) overlay and |dD| to show where they diverge.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — visualization (determinism: CLAUDE.md §4)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/summarize_run.m (oA, oB)
%   - Downstream Callers:analysis/build_decision_evidence.m
%   - Coupled Modules:   analysis/export_figure.m
%   - Verification Test: tests/unit/test_decision_stats.m
%
% INPUTS:       oA, oB — summarize_run outputs; labels — {label A, label B}; t_first_shed — time of the first shed cell [h]
%               (dotted marker); out_png — path
% OUTPUTS:      out_png (300 dpi) and .pdf. |dD| = 0 is drawn at 1e-9 mm on the log axis (bitwise identical).
% ========================================================================
f = figure('visible', 'off', 'position', [0 0 1400 520]);
subplot(1, 2, 1); hold on;
plot(oA.t, oA.D, '-', 'color', [0 114 178] / 255, 'linewidth', 2.5);
plot(oB.t, oB.D, '--', 'color', [230 159 0] / 255, 'linewidth', 1.8);
yl = ylim; plot(t_first_shed * [1 1], yl, 'k:');
xlabel('t [h]'); ylabel('D = 2 R_{eff} [mm]'); grid on; box on;
legend([labels, {'first shed cell'}], 'location', 'northwest'); title('diameter');
subplot(1, 2, 2);
[t, ia, ib] = intersect(oA.t, oB.t);
dD = abs(oA.D(ia) - oB.D(ib)); dD(dD == 0) = 1e-9;
semilogy(t, dD, 'k.-'); hold on;
semilogy(t_first_shed * [1 1], [1e-9 1], 'k:');
xlabel('t [h]'); ylabel('|D_A - D_B| [mm] (1e-9 = identical)'); grid on; box on;
title(sprintf('first difference at t = %g h', t(find(dD > 1e-9, 1))));
export_figure(f, out_png);
end
