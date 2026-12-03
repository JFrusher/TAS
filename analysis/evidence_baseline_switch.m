%% ========================================================================
% FILE:         analysis/evidence_baseline_switch.m
% ROLE:         Print the pre-registered tests H1-H4 and the reported observables of the 8 mm baseline (runs 47-56).
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — evaluation of the hypotheses in docs/EXPERIMENT_LOG.md 2026-12-02 (final-model baseline)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   results/runs/<id>/{snapshots.mat, run_manifest.json} of runs 47-56
%   - Downstream Callers:docs/EXPERIMENT_LOG.md (Evidence of the baseline entry)
%   - Coupled Modules:   src/metrics/compute_dormant_window.m (H1-H3), analysis/first_perfused_sprout_inside.m (H4),
%                        src/metrics/classify_switch_regime.m (crash count, D13 rule),
%                        analysis/evidence_baseline_boom_bust.m (what precedes each crash),
%                        analysis/compute_restart_sensitivity.m (restart against reference time)
%   - Verification Test: tests/unit/test_first_perfused_sprout_inside.m, tests/unit/test_classify_switch_regime.m,
%                        tests/unit/test_review_evidence.m (this script only prints what those functions return)
%
% PARAMETERS & UNITS:
%   - pass rules as registered: H1 >= 4/5 windows; H2 mean window D < 1.117 mm; H3 mean window start > 324 h;
%     H4 perfused sprout node inside the enclosed mask by 600 h and earlier restart, on >= 4/5 seeds
%   - closest cell to the domain edge over all snapshots [mm]: contact would be a censored end point
% ========================================================================
clear;
root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'analysis'));
ava = {'20261203T091509Z_ce967e80', '20261203T091305Z_ffada043', '20261203T090942Z_70f75a3a', ...
       '20261203T091717Z_e479c2c0', '20261203T104847Z_7ffeb9db'};                 % runs 47-51, seeds 1-5
vas = {'20261203T113705Z_b1867f4d', '20261203T113955Z_670d8d55', '20261203T115101Z_44fb62ae', ...
       '20261203T163911Z_776d38da', '20261203T172031Z_e7d322a1'};                 % runs 52-56, seeds 1-5
rd = @(id) fullfile(root, 'results', 'runs', id);
series = @(H) struct('t', [H.t], 'D', 2 * [H.R_eff], 'N', [H.N_prolif] + [H.N_hyp] + [H.N_nec], 'live', [H.N_prolif] + [H.N_hyp]);
edge_gap = @(S) min(arrayfun(@(q) min([q.cells.pos(:); S.params.domain.Lx - q.cells.pos(:, 1); ...
                                       S.params.domain.Ly - q.cells.pos(:, 2)]), S.results.snapshots));   % closest cell to the domain edge [mm]

fprintf('H1-H3, avascular (runs 47-51)\n');
starts = []; Ds = [];
for i = 1:numel(ava)
    S = load(fullfile(rd(ava{i}), 'snapshots.mat')); s = series(S.results.history); A(S.params.seed) = s; %#ok<SAGROW>
    w = compute_dormant_window(s.t', s.D', S.params.gate);
    m = jsondecode(fileread(fullfile(rd(ava{i}), 'run_manifest.json')));
    fprintf('  run %d seed %d (%s, %.0f s): window %d (longest %g h, %g-%g h, D %.3f mm); closest cell to the domain edge %.2f mm\n', ...
            46 + i, S.params.seed, m.metrics.status, m.runtime_sec, w.passes, w.duration_h, w.t_start_h, w.t_end_h, w.D_mean_mm, edge_gap(S));
    fprintf('     D at 384 / 432 / 528 / 1200 h: %s mm\n', mat2str(s.D(ismember(s.t, [384 432 528 1200])), 3));
    if w.passes, starts(end + 1) = w.t_start_h; Ds(end + 1) = w.D_mean_mm; end %#ok<SAGROW>
end
fprintf('  H1: %d of %d seeds have a window (needs >= 4)\n', numel(starts), numel(ava));
if isempty(starts)
    fprintf('  H2, H3: no window, so no plateau D or window start to compare\n');
else
    fprintf('  H2: mean window D %.3f mm (needs < 1.117); H3: mean window start %.0f h (needs > 324)\n', mean(Ds), mean(starts));
end

fprintf('\nH4, angiogenesis (runs 52-56), seed-matched to the avascular runs\n');
for i = 1:numel(vas)
    S = load(fullfile(rd(vas{i}), 'snapshots.mat')); s = series(S.results.history); m = jsondecode(fileread(fullfile(rd(vas{i}), 'run_manifest.json')));
    [tp, np] = first_perfused_sprout_inside(S.results.snapshots, S.params);
    r = classify_switch_regime(S.results.history, S.params);                  % only n_crashes is used: it does not depend on t_ref
    a = A(S.params.seed); k = ismember(s.t, [432 576 1200]); ka = ismember(a.t, [432 576 1200]);
    fprintf('  run %d seed %d (%s, %.0f s): perfused sprout node inside at %g h (%d nodes); crashes %d; closest cell to the domain edge %.2f mm\n', ...
            51 + i, S.params.seed, m.metrics.status, m.runtime_sec, tp, np, r.n_crashes, edge_gap(S));
    fprintf('     D at 432 / 576 / 1200 h: %s mm vs control %s mm; live cells / control %s\n', ...
            mat2str(s.D(k), 3), mat2str(a.D(ka), 3), mat2str(s.live(k) ./ a.live(ka), 3));
    R = compute_restart_sensitivity(a.t, a.N, s.t, s.N, [288 336 384 432], 1.5);
    fprintf('     restart (cells > 1.5 x N(t_ref)) for t_ref 288 / 336 / 384 / 432 h: control %s h, angiogenesis %s h\n', ...
            mat2str(R(:, 3)'), mat2str(R(:, 4)'));
    H = S.results.history(end);
    fprintf('     at %g h: shed %d, born %d, died %d, removed %d; edge modes l = 2-4 %s\n', H.t, H.N_shed, H.n_born, ...
            H.n_died, H.n_removed, mat2str(H.edge_modes(2:4), 2));
end
if isempty(starts)
    fprintf('  H4 restart half: the reference time (mean window start of 47-51) does not exist; not testable as registered\n');
end
