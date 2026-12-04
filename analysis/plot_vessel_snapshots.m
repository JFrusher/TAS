function plot_vessel_snapshots(snapshots, params, times, out_png)
%% ========================================================================
% FILE:         analysis/plot_vessel_snapshots.m
% ROLE:         Figure of the tumour and its vessel network at chosen snapshot times of one run.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — visualization of recorded state
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   recorded snapshots and params (results/runs/<run_id>/snapshots.mat)
%   - Downstream Callers:analysis/build_readme_assets.m
%   - Coupled Modules:   analysis/draw_tumour_vessels.m, analysis/export_figure.m
%   - Verification Test: tests/unit/test_readme_assets.m
%
% INPUTS:       snapshots — struct array; params — the run's params; times [h] — snapshot times to show; out_png — path
% OUTPUTS:      out_png (300 dpi) and .pdf; error plot_vessel_snapshots:time if a time is not a snapshot
% ========================================================================
t = [snapshots.t]; n = numel(times);
f = figure('visible', 'off', 'position', [0 0 380 * n, 420]);
for j = 1:n
    k = find(abs(t - times(j)) < 1e-9, 1);
    if isempty(k), error('plot_vessel_snapshots:time', 't = %g h is not a snapshot time.', times(j)); end
    subplot(1, n, j); draw_tumour_vessels(snapshots(k), params);
    title(sprintf('t = %g h, %d cells', t(k), size(snapshots(k).cells.pos, 1)));
    xlabel('x [mm]'); if j == 1, ylabel('y [mm]'); end
end
export_figure(f, out_png);
end
