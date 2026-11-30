function plot_shape_metrics(snapshots, params, out_png)
%% ========================================================================
% FILE:         analysis/plot_shape_metrics.m
% ROLE:         Plot edge shape and internal-structure metrics over the snapshots of one run.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — visualization / reporting (see src/ module headers)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   results/runs/<run_id>/snapshots.mat (snapshots), src/metrics/compute_shape_metrics.m
%   - Downstream Callers:analysis/write_run_report.m
%   - Coupled Modules:   none
%   - Verification Test: tests/unit/test_run_records_pipeline.m
%
% INPUTS:       snapshots struct array (t, cells, c); params; out_png
% OUTPUTS:      PNG at out_png (300 dpi) + vector PDF (analysis/export_figure.m)
% ASSUMPTIONS:  One compute_shape_metrics call per snapshot.
% ========================================================================
oi = [0 114 178; 230 159 0; 0 158 115; 204 121 167; 90 90 90] / 255;
n = numel(snapshots);
t = [snapshots.t];
M = arrayfun(@(s) compute_shape_metrics(s.cells, s.c, params), snapshots);
f = figure('visible', 'off', 'position', [0 0 1500 420]);
subplot(1, 3, 1); hold on;
plot(t, [M.perimeter_factor], '-o', 'color', oi(4, :), 'markersize', 3, 'linewidth', 2);
plot(t, 1 + [M.roughness], '-s', 'color', oi(2, :), 'markersize', 3, 'linewidth', 2);
xlabel('t [h]'); legend('perimeter / circle', '1 + roughness', 'location', 'northwest'); title('edge shape'); grid on; box on;
subplot(1, 3, 2); hold on;
plot(t, 1e3 * [M.viable_depth], '-o', 'color', oi(2, :), 'markersize', 3, 'linewidth', 2);
plot(t, 1e3 * [M.prolif_depth], '-o', 'color', oi(3, :), 'markersize', 3, 'linewidth', 2);
plot(t, 1e3 * [M.cavity_radius], '-o', 'color', oi(5, :), 'markersize', 3, 'linewidth', 2);
xlabel('t [h]'); ylabel('[\mum]'); legend('viable depth', 'prolif rim depth', 'cavity radius', 'location', 'northwest'); title('internal structure'); grid on; box on;
subplot(1, 3, 3); hold on;
plot(t, [M.c_prolif], '-o', 'color', oi(1, :), 'markersize', 3, 'linewidth', 2);
plot(t([1 n]), params.abm.c_hyp * [1 1], '--', 'color', oi(2, :));
xlabel('t [h]'); ylabel('c [-]'); legend('O_2 at proliferating cells', 'c_{hyp}', 'location', 'southeast'); title('rim oxygenation'); grid on; box on;
export_figure(f, out_png);
end
