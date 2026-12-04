function plot_domain_fields(snap, params, out_png)
%% ========================================================================
% FILE:         analysis/plot_domain_fields.m
% ROLE:         Figure of the model geometry at one snapshot: oxygen and VEGF fields with the perfused vessels.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — visualization of recorded state
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   recorded snapshots (c, v [-], vessels) and params
%   - Downstream Callers:analysis/build_readme_assets.m
%   - Coupled Modules:   analysis/export_figure.m
%   - Verification Test: tests/unit/test_readme_assets.m
%
% INPUTS:       snap — one snapshot; params — the run's params; out_png — path
% OUTPUTS:      out_png (300 dpi) and .pdf. Fields on the PDE grid, viridis colour map; cells are not drawn so the
%               fields inside the tumour stay visible.
% ========================================================================
d = params.domain; x = ((1:d.Nx) - 0.5) * d.dx; y = ((1:d.Ny) - 0.5) * d.dy;
v = snap.vessels; e = v.edges; P = v.nodes.pos;
on = abs(e.Q) > params.vasc.Q_perfused;
X = [P(e.node_a(on), 1)'; P(e.node_b(on), 1)'; nan(1, nnz(on))];
Y = [P(e.node_a(on), 2)'; P(e.node_b(on), 2)'; nan(1, nnz(on))];
F = {snap.c, snap.v}; lab = {'oxygen c [-]', 'VEGF v [-]'};
f = figure('visible', 'off', 'position', [0 0 1000, 460]);
for j = 1:2
    subplot(1, 2, j); imagesc(x, y, F{j}); set(gca, 'ydir', 'normal'); hold on; colormap(gca, viridis(256));
    plot(X(:), Y(:), '-', 'color', [1 1 1], 'linewidth', 1.2);              % perfused vessels (parents included)
    axis equal; axis([0 d.Lx 0 d.Ly]); box on; cb = colorbar; ylabel(cb, lab{j});
    xlabel('x [mm]'); ylabel('y [mm]'); title(sprintf('%s at t = %g h', lab{j}(1:find(lab{j} == ' ', 1) - 1), snap.t));
end
export_figure(f, out_png);
end
