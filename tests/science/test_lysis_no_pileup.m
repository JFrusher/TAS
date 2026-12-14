%% ========================================================================
% FILE:         tests/science/test_lysis_no_pileup.m
% ROLE:         Check that the tissue flow does not compress an overlapped necrotic core as it lyses (no runaway pile-up).
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Greenspan1976] Greenspan (1976). J Theor Biol 56(1):229-242. DOI: 10.1016/S0022-5193(76)80054-9
%                | Used for: the tissue flow closes only space that lysis frees
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/lyse_necrotic_cells.m, src/abm/apply_tissue_flow.m, src/abm/project_cells_to_grid.m,
%                        tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   tests/unit/test_apply_tissue_flow.m
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
p = small_test_params(); rng(1, 'twister');
c0 = [0.5 0.5]; r = p.abm.r_cell;
[gx, gy] = meshgrid(-0.2:1.8 * r:0.2);                     % viable tissue, slightly overlapped
viable = [gx(:), gy(:)]; viable = viable(hypot(viable(:, 1), viable(:, 2)) < 0.2 & hypot(viable(:, 1), viable(:, 2)) > 0.06, :);
th = 2 * pi * rand(600, 1); rr = 0.06 * sqrt(rand(600, 1));
dead = [rr .* cos(th), rr .* sin(th)];                   % necrotic core packed about 5-fold (run 60 at 768 h: up to 34-fold)
cells.pos = c0 + [viable; dead];
n = size(cells.pos, 1); nd = size(dead, 1);
cells.state = [ones(n - nd, 1, 'uint8'); 3 * ones(nd, 1, 'uint8')];
cells.radius = r * ones(n, 1); cells.age = zeros(n, 1); cells.hyp_time = zeros(n, 1); cells.sigma = zeros(n, 1);
pack = @(c) sum(pi * c.radius(c.state == 3).^2) / (2 * pi * mean(sum((c.pos(c.state == 3, :) - c0).^2, 2)));   % disc area / footprint (uniform disc: area = 2 pi <r^2>)
k0 = pack(cells);
for s = 1:20
    [cells, lost] = lyse_necrotic_cells(cells, p);
    cells.pos = apply_tissue_flow(cells.pos, lost, project_cells_to_grid(cells, p).phi_total, p);
end                                                       % no mechanics: isolates the flow (run 60's core was too large for it to relax)
k1 = pack(cells);
fprintf('Lysis pile-up: necrotic core packing %.2f -> %.2f over %g h\n', k0, k1, 20 * p.time.dt_bio);
assert(k1 <= 1.02 * k0);                                  % packing may not grow; the full-disc sink grew it as exp((phi - 1) k_lys t)
