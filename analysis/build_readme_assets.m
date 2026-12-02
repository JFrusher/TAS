function build_readme_assets(root)
%% ========================================================================
% FILE:         analysis/build_readme_assets.m
% ROLE:         Regenerate the README figures and animation from recorded runs into docs/readme/.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — orchestration of figure scripts over recorded data
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   results/runs/20261201T223840Z_82b06617/snapshots.mat (run 45: angiogenesis, seed 3)
%   - Downstream Callers:README.md (figures), run by hand after new runs
%   - Coupled Modules:   analysis/{plot_vessel_snapshots, plot_domain_fields, write_growth_animation}.m;
%                        decision figures in docs/report/decisions/figures/ (analysis/build_decision_evidence.m)
%   - Verification Test: tests/unit/test_readme_assets.m
%
% INPUTS:       root — repository root
% OUTPUTS:      docs/readme/{vessel_snapshots, domain_fields}.{png,pdf}, docs/readme/growth.gif
% ASSUMPTIONS:  Run 45 is shown because its first boom and bust (peak 9 448 cells at 432 h, 2 855 at 480 h) and
%               regrowth (816 h) fall on snapshot times (every 48 h).
% ========================================================================
out = fullfile(root, 'docs', 'readme');
if ~exist(out, 'dir'), mkdir(out); end
L = load(fullfile(root, 'results', 'runs', '20261201T223840Z_82b06617', 'snapshots.mat'));
S = L.results.snapshots;
plot_vessel_snapshots(S, L.params, [336 432 480 816], fullfile(out, 'vessel_snapshots.png'));
plot_domain_fields(S([S.t] == 432), L.params, fullfile(out, 'domain_fields.png'));
write_growth_animation(S, L.params, fullfile(out, 'growth.gif'), 0.35);
end
