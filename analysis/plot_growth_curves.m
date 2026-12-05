function plot_growth_curves(history, out_png)
%% ========================================================================
% FILE:         analysis/plot_growth_curves.m
% ROLE:         Plot diameter, growth rate and cell counts of one run.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — visualization / reporting (see src/ module headers)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   results/runs/<run_id>/snapshots.mat (history)
%   - Downstream Callers:analysis/write_run_report.m
%   - Coupled Modules:   none
%   - Verification Test: tests/unit/test_run_records_pipeline.m
%
% INPUTS:       history struct array (t [h], R_eff [mm], N_prolif, N_hyp, N_nec); out_png path
% OUTPUTS:      PNG at out_png (300 dpi) + vector PDF (analysis/export_figure.m)
% ASSUMPTIONS:  Okabe-Ito colours (colourblind-safe); dormant band 1-2 mm and 0.2 um/h growth-rate limit drawn for reference.
% ========================================================================
oi = [0 114 178; 230 159 0; 0 158 115; 90 90 90; 213 94 0] / 255;
t = [history.t]; R = [history.R_eff];
f = figure('visible', 'off', 'position', [0 0 1500 420]);
subplot(1, 3, 1); hold on;
patch([0 t(end) t(end) 0], [1 1 2 2], [0.9 0.9 0.9], 'edgecolor', 'none');
plot(t, 2 * R, 'color', oi(1, :), 'linewidth', 2);
xlabel('t [h]'); ylabel('D = 2 R_{eff} [mm]'); title('diameter (grey: 1-2 mm band)'); grid on; box on;
subplot(1, 3, 2); hold on;
dR = 1e3 * diff(R) ./ diff(t);
w = min(5, numel(dR) - 1);                         % Octave: 2 <= window < length
if w >= 2, dR = movmean(dR, w); end
plot(t(2:end), dR, 'color', oi(1, :), 'linewidth', 2);
plot(t([1 end]), [0.2 0.2], '--', 'color', oi(5, :)); plot(t([1 end]), -[0.2 0.2], '--', 'color', oi(5, :));
xlabel('t [h]'); ylabel('dR_{eff}/dt [\mum/h] (5-pt mean)'); title('growth rate (dashed: \pm0.2 \mum/h)'); grid on; box on;
subplot(1, 3, 3); hold on;
plot(t, [history.N_prolif], 'color', oi(3, :), 'linewidth', 2);
plot(t, [history.N_hyp], 'color', oi(2, :), 'linewidth', 2);
plot(t, [history.N_nec], 'color', oi(4, :), 'linewidth', 2);
xlabel('t [h]'); ylabel('cells'); legend('proliferative', 'hypoxic', 'necrotic', 'location', 'northwest'); title('cells by state'); grid on; box on;
export_figure(f, out_png);
end
