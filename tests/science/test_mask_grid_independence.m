%% ========================================================================
% FILE:         tests/science/test_mask_grid_independence.m
% ROLE:         Science check: the tumor mask of a fixed set of cells is the same at dx 10 and 20 um.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — numerical convergence check (EXPERIMENT_LOG, Phase 2 step 2.0a)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/compute_tumor_masks.m, src/abm/project_cells_to_grid.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   src/abm/apply_tissue_flow.m, src/metrics/compute_growth_metrics.m (consume the masks)
%   - Verification Test: (this file)
%
% PARAMETERS & UNITS:
%   - Jittered hexagonal packing at 0.9 cell diameters [mm]; a closed ring (inner 0.15, outer 0.40 mm) and
%     the same ring with a 100 um channel cut through it.
%   - Tolerances from pixel quantization, not the closing rule: a 20 um pixel holding any cell centre counts
%     as occupied, so the coarse footprint sits ~half a pixel further out (closed area within 10 %,
%     enclosed within 5 %), and a channel's empty width shifts by up to one pixel, so the seal threshold
%     (~40 um, two cell diameters) is resolved to +-20 um at dx 20 um. Measured: a 60 um channel is open
%     at dx 10 um and sealed at dx 20 um; 100 um is open on both.
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

p = small_test_params(); p.domain.Lx = 1.2; p.domain.Ly = 1.2;
a = 0.9 * 2 * p.abm.r_cell;                                % centre spacing [mm]
[i, j] = meshgrid(-40:40);
xy = [a * (i(:) + 0.5 * mod(j(:), 2)), a * sqrt(3) / 2 * j(:)];
rng(7, 'twister'); xy = xy + 0.1 * a * (rand(size(xy)) - 0.5);
r = hypot(xy(:, 1), xy(:, 2));

shapes = {r > 0.15 & r < 0.40, r > 0.15 & r < 0.40 & ~(abs(xy(:, 2)) < 0.05 & xy(:, 1) > 0)};
for s = 1:2
    pos = xy(shapes{s}, :) + 0.6;
    n = size(pos, 1);
    cells = struct('pos', pos, 'state', ones(n, 1, 'uint8'), 'radius', p.abm.r_cell * ones(n, 1), 'sigma', zeros(n, 1));
    A = zeros(2, 3);
    for g = 1:2
        q = p; q.domain.dx = 0.01 * g; q.domain.dy = q.domain.dx;
        q.domain.Nx = round(q.domain.Lx / q.domain.dx); q.domain.Ny = q.domain.Nx;
        [cl, en] = compute_tumor_masks(project_cells_to_grid(cells, q).phi_total, q);
        A(g, :) = [nnz(cl), nnz(en), nnz(en & ~cl)] * q.domain.dx^2;
    end
    fprintf('Mask grid check, shape %d: closed %.4f / %.4f mm^2, enclosed %.4f / %.4f mm^2 (dx 10 / 20 um)\n', s, A(:, 1), A(:, 2));
    assert(abs(A(1, 1) / A(2, 1) - 1) < 0.10 && abs(A(1, 2) / A(2, 2) - 1) < 0.05);   % footprint, enclosed area
    if s == 1
        assert(all(abs(A(:, 3) / (pi * 0.15^2) - 1) < 0.15));  % closed ring: the hole is enclosed void on both grids
    else
        assert(all(A(:, 3) < 1e-3));                            % 100 um channel: open on both grids, no void
    end
end
