function build_readme_assets(root)
%% ========================================================================
% FILE:         analysis/build_readme_assets.m
% ROLE:         Regenerate the README figures and animation from recorded runs into docs/readme/.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — orchestration of figure scripts over recorded data
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   results/runs/20261201T223840Z_82b06617/snapshots.mat (run 45: angiogenesis, seed 3);
%                        runs 43-45 (angiogenesis, seeds 1-3; ids from analysis/decision_registry.m) for the mechanism figures;
%                        results/runs/20261203T113705Z_b1867f4d/snapshots.mat (run 52: final model, seed 1) for the geometry
%   - Downstream Callers:README.md (figures), run by hand after new runs
%   - Coupled Modules:   analysis/{plot_vessel_snapshots, plot_domain_fields, write_growth_animation,
%                        plot_necrosis_kymograph, plot_network_timeseries}.m;
%                        decision figures in docs/report/decisions/figures/ (analysis/build_decision_evidence.m)
%   - Verification Test: tests/unit/test_readme_assets.m
%
% INPUTS:       root — repository root
% OUTPUTS:      docs/readme/{vessel_snapshots, domain_fields, kymograph, network}.{png,pdf}, docs/readme/growth.gif
% ASSUMPTIONS:  Run 45 is shown because its first boom and bust (peak 9 448 cells at 432 h, 2 855 at 480 h) and
%               regrowth (816 h) fall on snapshot times (every 48 h).
% ========================================================================
out = fullfile(root, 'docs', 'readme');
if ~exist(out, 'dir'), mkdir(out); end
L = load(fullfile(root, 'results', 'runs', '20261201T223840Z_82b06617', 'snapshots.mat'));
S = L.results.snapshots;
plot_vessel_snapshots(S, L.params, [336 432 480 816], fullfile(out, 'vessel_snapshots.png'));
F = load(fullfile(root, 'results', 'runs', '20261203T113705Z_b1867f4d', 'snapshots.mat'));   % run 52: final model at 8 mm, angiogenesis, seed 1
plot_domain_fields(F.results.snapshots([F.results.snapshots.t] == 432), F.params, fullfile(out, 'domain_fields.png'));
write_growth_animation(S, L.params, fullfile(out, 'growth.gif'), 0.35);
ids = {'20261201T225008Z_d9148ae7', '20261201T223342Z_995b33ff', '20261201T223840Z_82b06617'};   % runs 43-45
lab = {'Run 43 (seed 1)', 'Run 44 (seed 2)', 'Run 45 (seed 3)'}; [Sa, Ha] = deal(cell(1, 3));
for k = 1:3
    d = fullfile(root, 'results', 'runs', ids{k}); mf = dir(fullfile(d, '*.mat'));   % crash_state.mat for run 43
    R = load(fullfile(d, mf(1).name), 'results'); Sa{k} = R.results.snapshots; Ha{k} = R.results.history;
end
plot_necrosis_kymograph(Sa, Ha, lab, L.params, fullfile(out, 'kymograph.png'));
plot_network_timeseries(Sa, Ha, lab, L.params, fullfile(out, 'network.png'));
end
