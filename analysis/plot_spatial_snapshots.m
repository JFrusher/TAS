function plot_spatial_snapshots(snapshots, out_png)
%% ========================================================================
% FILE:         analysis/plot_spatial_snapshots.m
% ROLE:         Plot cell states at four evenly spaced snapshot times of one run.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — visualization / reporting (see src/ module headers)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   results/runs/<run_id>/snapshots.mat (snapshots)
%   - Downstream Callers:analysis/write_run_report.m
%   - Coupled Modules:   none
%   - Verification Test: tests/unit/test_run_records_pipeline.m
%
% INPUTS:       snapshots struct array (t [h], cells.pos [mm], cells.state); out_png path
% OUTPUTS:      PNG at out_png (300 dpi) + vector PDF (analysis/export_figure.m)
% ASSUMPTIONS:  Shared 2 mm window centred on the final centroid; Okabe-Ito state colours.
% ========================================================================
stc = [0 158 115; 230 159 0; 90 90 90] / 255;
pick = unique(round(linspace(1, numel(snapshots), 4)));
ctr = mean(snapshots(end).cells.pos, 1);
f = figure('visible', 'off', 'position', [0 0 400 * numel(pick) 430]);
for j = 1:numel(pick)
    subplot(1, numel(pick), j); hold on;
    c = snapshots(pick(j)).cells;
    for st = 3:-1:1
        m = c.state == st;
        scatter(c.pos(m, 1), c.pos(m, 2), 2, stc(st, :), 'filled');
    end
    axis equal; axis([ctr(1) - 1, ctr(1) + 1, ctr(2) - 1, ctr(2) + 1]); box on;
    title(sprintf('t = %g h', snapshots(pick(j)).t)); xlabel('x [mm]'); if j == 1, ylabel('y [mm]'); end
end
export_figure(f, out_png);
end
