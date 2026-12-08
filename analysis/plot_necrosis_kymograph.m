function plot_necrosis_kymograph(S, H, labels, params, out_png)
%% ========================================================================
% FILE:         analysis/plot_necrosis_kymograph.m
% ROLE:         Kymograph of cell state against distance from the tumour centroid and time, one panel per run.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — visualization of recorded state
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   recorded snapshots (cells.pos [mm], cells.state) and history (t [h], R_eff [mm])
%   - Downstream Callers:analysis/build_readme_assets.m
%   - Coupled Modules:   analysis/plot_boom_bust.m (D13 counts behind the same waves), analysis/export_figure.m
%   - Verification Test: tests/unit/test_mechanism_assets.m
%
% INPUTS:       S — 1 x n cell of snapshot struct arrays; H — 1 x n cell of history struct arrays; labels — 1 x n;
%               params — the runs' params (domain.dx); out_png — path
% OUTPUTS:      out_png (300 dpi) and .pdf. Pixel (r, t) has the colour of the most numerous state among the cells in
%               that radial bin at that snapshot; white = no cells. Black line: R_eff. Drawn as a flat surface, not
%               an image, because the PDF export (gl2ps) drops images.
% ASSUMPTIONS:  r is measured from the centroid of all cells at each snapshot; bins are 2 dx wide. Time resolution
%               is the snapshot interval (48 h in runs 40-45), so a pixel spans 48 h.
% ========================================================================
stc = [0 158 115; 230 159 0; 90 90 90] / 255;                          % proliferating, hypoxic, necrotic (draw_tumour_vessels)
dr = 2 * params.domain.dx; n = numel(S);
rmax = 0;
for k = 1:n
    for j = 1:numel(S{k})
        p = S{k}(j).cells.pos; rmax = max([rmax; hypot(p(:, 1) - mean(p(:, 1)), p(:, 2) - mean(p(:, 2)))]);
    end
end
edges = 0:dr:(ceil(rmax / dr) * dr + dr); rc = edges(1:end - 1) + dr / 2;
f = figure('visible', 'off', 'position', [0 0 900, 260 * n]);
for k = 1:n
    s = S{k}; t = [s.t]; I = ones(numel(rc), numel(t), 3);
    for j = 1:numel(s)
        p = s(j).cells.pos; r = hypot(p(:, 1) - mean(p(:, 1)), p(:, 2) - mean(p(:, 2)));
        b = discretize_r(r, edges); N = zeros(numel(rc), 3);
        for st = 1:3, N(:, st) = accumarray(b(s(j).cells.state == st), 1, [numel(rc), 1]); end
        [~, dom] = max(N, [], 2); occ = sum(N, 2) > 0;
        I(occ, j, :) = reshape(stc(dom(occ), :), [], 1, 3);
    end
    te = [t - 24, t(end) + 24]; if numel(t) > 1, te = [t(1) - (t(2) - t(1)) / 2, (t(1:end - 1) + t(2:end)) / 2, t(end) + (t(end) - t(end - 1)) / 2]; end
    [Te, Re] = meshgrid(te, edges);                                     % pixel corners
    I(end + 1, end + 1, :) = 1;                                         % Octave wants C the size of Z; flat faces ignore the last row/column
    subplot(n, 1, k); surface(Te, Re, zeros(size(Te)), I, 'edgecolor', 'none', 'facecolor', 'flat'); hold on;
    plot([H{k}.t], [H{k}.R_eff], 'k-', 'linewidth', 1.2);
    xlim(te([1 end])); ylim([0 edges(end)]);
    ylabel('r from centroid [mm]'); title(labels{k}); box on;
    if k == n, xlabel('t [h]'); end
end
for st = 1:3, hl(st) = patch(nan, nan, stc(st, :)); end
hl(4) = plot(nan, nan, 'k-', 'linewidth', 1.2);
legend(hl, {'proliferating', 'hypoxic', 'necrotic', 'R_{eff}'}, 'location', 'northwest');
set(findall(f, '-property', 'FontSize'), 'FontSize', 11);
export_figure(f, out_png);
end

function b = discretize_r(r, edges)
[~, b] = histc(r, edges); b(b == 0) = numel(edges) - 1;               % r = last edge falls in the last bin
end
