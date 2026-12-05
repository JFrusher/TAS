%% ========================================================================
% FILE:         analysis/evidence_baseline_boom_bust.m
% ROLE:         Test the D13 boom-bust chain (perfusion collapse, necrosis wave, crash) and its co-option gate on runs 52-56.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — D13 (docs/EXPERIMENT_LOG.md 2026-12-01 addendum) and h* of docs/COOPTION_DORMANCY.md Eq. 2
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   results/runs/<id>/snapshots.mat of runs 47-56 (results.history, results.snapshots, params)
%   - Downstream Callers:docs/EXPERIMENT_LOG.md (crash mechanism in the baseline entry)
%   - Coupled Modules:   analysis/plot_boom_bust.m (waves, busts, lags; figure), analysis/find_perfusion_collapses.m,
%                        analysis/predict_core_onset.m (h*), analysis/evidence_baseline_switch.m (crash counts)
%   - Verification Test: tests/unit/test_decision_stats.m (plot_boom_bust), tests/unit/test_find_perfusion_collapses.m,
%                        tests/unit/test_predict_core_onset.m (this script only prints what those functions return)
%
% PARAMETERS & UNITS:
%   - D13 thresholds as registered: wave > 2000 new necrotic cells per 12 h sample; crash > 10 % fall in cells per sample
%   - collapse: perfused sprout segments < 0.5 x their maximum over the previous 120 h (10 samples), maximum >= 200
%   - a collapse and a wave match when their onsets lie within 48 h [h]
%   - h* at phi_v = 1.22, the avascular baseline value (docs/COOPTION_DORMANCY.md section 2) [-]
% ========================================================================
clear;
root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'analysis'));
ava = {'20261203T091509Z_ce967e80', '20261203T091305Z_ffada043', '20261203T090942Z_70f75a3a', ...
       '20261203T091717Z_e479c2c0', '20261203T104847Z_7ffeb9db'};                 % runs 47-51, seeds 1-5
vas = {'20261203T113705Z_b1867f4d', '20261203T113955Z_670d8d55', '20261203T115101Z_44fb62ae', ...
       '20261203T163911Z_776d38da', '20261203T172031Z_e7d322a1'};                 % runs 52-56, seeds 1-5
ld = @(id) load(fullfile(root, 'results', 'runs', id, 'snapshots.mat'));
fig = fullfile(root, 'docs', 'report', 'figures', 'boom_bust_baseline.png');

fprintf('Controls (runs 47-51): largest 12 h gain in necrotic cells and largest 12 h fall in cells\n');
for i = 1:numel(ava)
    S = ld(ava{i}); H = S.results.history; N = [H.N_prolif] + [H.N_hyp] + [H.N_nec];
    fprintf('  seed %d: %d cells (wave threshold 2000); %.1f %% (crash threshold 10 %%)\n', i, max(diff([H.N_nec])), ...
            100 * max(1 - N(2:end) ./ N(1:end - 1)));
end

Hv = cell(1, numel(vas));
for i = 1:numel(vas), S = ld(vas{i}); Hv{i} = S.results.history; end
ev = plot_boom_bust(Hv, arrayfun(@(i) sprintf('seed %d', i), 1:numel(vas), 'uni', 0), 2000, 0.1, fig);
fprintf('\nAngiogenesis (runs 52-56); figure %s\n', fig);
for i = 1:numel(vas)
    S = ld(vas{i}); p = S.params; d = p.domain; H = S.results.history; s = S.results.snapshots; ts = [s.t];
    t = [H.t]; ps = [H.N_perfused_sprout_segments];
    mx = arrayfun(@(j) max(ps(max(j - 10, 1):j)), 1:numel(t));               % as in find_perfusion_collapses
    fprintf('  seed %d: crashes at %s h, loss %s, %s h after the last wave\n', i, mat2str(ev(i).bust_h), ...
            mat2str(ev(i).bust_loss, 2), mat2str(ev(i).lag_h));
    for w = ev(i).wave_h
        k = find(t == w); ke = min(k + 4, numel(t));
        fprintf('     wave %4g h: perfused sprout segments / their 120 h maximum %.3f at onset, lowest %.3f to +48 h\n', ...
                w, ps(k) / mx(k), min(ps(k:ke)) / mx(k));
    end
    [~, hstar] = predict_core_onset(p, 1.22);
    for k = find_perfusion_collapses(ps, 10, 0.5, 200)
        q = s(find(ts < t(k), 1, 'last'));                                     % last snapshot before the collapse
        ci = sub2ind([d.Ny, d.Nx], floor(q.cells.pos(:, 2) / d.dy) + 1, floor(q.cells.pos(:, 1) / d.dx) + 1);
        fprintf('     collapse %4g h (%4d -> %4d segments): wave within 48 h %s; at %g h, %d live cells on host bed < h* = %.3f\n', ...
                t(k), mx(k), ps(k), mat2str(ev(i).wave_h(abs(ev(i).wave_h - t(k)) <= 48)), q.t, ...
                nnz(q.cells.state ~= 3 & q.host_bed(ci) < hstar), hstar);
    end
end
