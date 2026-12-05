function plot_krogh_profiles(prof, c_hyp, out_png)
%% ========================================================================
% FILE:         analysis/plot_krogh_profiles.m
% ROLE:         Figure of numerical against analytical steady O2 profiles: 1D slab and radial disc.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Krogh1919] Krogh (1919). J Physiol 52(6):409-415. DOI: 10.1113/jphysiol.1919.sp001839 | Used for: exact
%                profiles shown (slab cosh(s/L)/cosh(H/L), disc I0(r/L)/I0(R/L))
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   profiles recorded by a Krogh verification run (same solves as
%                        tests/science/test_krogh_diffusion_limit.m, stages 1-2)
%   - Downstream Callers:analysis/build_readme_assets.m (once that run is recorded)
%   - Coupled Modules:   analysis/export_figure.m
%   - Verification Test: tests/unit/test_mechanism_assets.m
%
% INPUTS:       prof.slab.{x [mm], c_num, c_exact [-], d_exact, d_num [mm]} — profile across the band and hypoxic
%               depth measured from the band edge; prof.disc.{x [mm], c_num, c_exact [-], d_exact, d_num [mm]} —
%               profile against radius and hypoxic onset radius; c_hyp [-]; out_png — path
% OUTPUTS:      out_png (300 dpi) and .pdf
% ========================================================================
pn = {'slab', 'disc'};
tl = {'1D slab: c = cosh(s/L) / cosh(H/L)', 'Disc: c = I_0(r/L) / I_0(R/L)'};
xl = {'s, across the band [mm]', 'r [mm]'};
f = figure('visible', 'off', 'position', [0 0 1000, 420]);
for j = 1:2
    q = prof.(pn{j});
    subplot(1, 2, j); hold on; box on;
    plot(q.x, q.c_exact, '-', 'color', [0 114 178] / 255, 'linewidth', 1.6);
    plot(q.x, q.c_num, 'o', 'color', [213 94 0] / 255, 'markersize', 4);
    plot(xlim(), [c_hyp c_hyp], 'k:');
    xlabel(xl{j}); ylabel('oxygen c [-]'); title(tl{j});
    text(0.03, 0.08, sprintf('hypoxic depth: exact %.1f \\mum, numeric %.1f \\mum', 1e3 * q.d_exact, 1e3 * q.d_num), ...
        'units', 'normalized');
end
legend({'analytical', 'numerical', 'c_{hyp}'}, 'location', 'north');
set(findall(f, '-property', 'FontSize'), 'FontSize', 11);
export_figure(f, out_png);
end
