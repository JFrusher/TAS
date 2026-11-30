function plot_radial_profiles(cells, c, params, out_png)
%% ========================================================================
% FILE:         analysis/plot_radial_profiles.m
% ROLE:         Plot the final radial O2 profile and cell states by radius of one run.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — visualization / reporting (see src/ module headers)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   results/runs/<run_id>/snapshots.mat (final snapshot)
%   - Downstream Callers:analysis/write_run_report.m
%   - Coupled Modules:   none
%   - Verification Test: tests/unit/test_run_records_pipeline.m
%
% INPUTS:       cells (pos [mm], state); c [Ny x Nx] O2 [-]; params (domain, abm.c_hyp, abm.c_nec); out_png
% OUTPUTS:      PNG at out_png (300 dpi) + vector PDF (analysis/export_figure.m)
% ASSUMPTIONS:  Azimuthal means around the cell centroid in 40 um shells.
% ========================================================================
oi = [0 114 178; 230 159 0; 90 90 90] / 255;
stc = [0 158 115; 230 159 0; 90 90 90] / 255;
ctr = mean(cells.pos, 1);
x = ((1:params.domain.Nx) - 0.5) * params.domain.dx;
[X, Y] = meshgrid(x);
rg = hypot(X - ctr(1), Y - ctr(2));
rc = hypot(cells.pos(:, 1) - ctr(1), cells.pos(:, 2) - ctr(2));
e = 0:0.04:max(rc) + 0.2;
mid = e(1:end-1) + 0.02;
cm = arrayfun(@(a) mean(c(rg >= a & rg < a + 0.04)), e(1:end-1));
cnt = zeros(numel(mid), 3);
for st = 1:3
    cnt(:, st) = accumarray(min(floor(rc(cells.state == st) / 0.04) + 1, numel(mid)), 1, [numel(mid), 1]);
end
f = figure('visible', 'off', 'position', [0 0 1100 420]);
subplot(1, 2, 1); hold on;
plot(mid, cm, 'color', oi(1, :), 'linewidth', 2);
plot(mid([1 end]), params.abm.c_hyp * [1 1], '--', 'color', oi(2, :));
plot(mid([1 end]), params.abm.c_nec * [1 1], '--', 'color', oi(3, :));
xlabel('r from centroid [mm]'); ylabel('mean c [-]'); legend('O_2', 'c_{hyp}', 'c_{nec}', 'location', 'northwest'); grid on; box on; title('final O_2 profile');
subplot(1, 2, 2);
b = bar(mid, cnt, 'stacked');
for st = 1:3, set(b(st), 'facecolor', stc(st, :), 'edgecolor', 'none'); end
xlabel('r from centroid [mm]'); ylabel('cells per 40 \mum shell'); legend('proliferative', 'hypoxic', 'necrotic', 'location', 'northwest'); box on; title('final cell states by radius');
export_figure(f, out_png);
end
