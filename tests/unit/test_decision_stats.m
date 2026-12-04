%% ========================================================================
% FILE:         tests/unit/test_decision_stats.m
% ROLE:         Unit-test the decision-evidence statistics, the decision figures and the decision registry.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (reference values computed by hand / standard tables)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/{seed_stats, anova_oneway, decision_registry, plot_seed_replicates,
%                        plot_gamma_dose_response, plot_fix_identity, plot_gamma_literature_range,
%                        plot_angio_switch, plot_boom_bust}.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   analysis/build_decision_evidence.m, analysis/summarize_run.m (run on recorded data by rebuild_run_records)
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'analysis'), fullfile(root, 'tests', 'helpers'));

%% seed_stats: n = 1 has no spread; n = 3 matches hand values (t_{0.975,2} = 4.303)
s = seed_stats(5);
assert(s.n == 1 && s.mean == 5 && isnan(s.sd) && all(isnan(s.ci)));
s = seed_stats([264 288 312]);
assert(s.n == 3 && s.mean == 288 && abs(s.sd - 24) < 1e-12);
assert(max(abs(s.ci - (288 + [-1 1] * 4.303 * 24 / sqrt(3)))) < 1e-9);

%% seed_stats errors: empty, NaN, beyond the t table
for x = {[], [1 NaN], 1:32}
    try, seed_stats(x{1}); error('x:noThrow', 'no throw');
    catch e, assert(any(strcmp(e.identifier, {'seed_stats:input', 'seed_stats:tooMany'}))); end
end

%% anova_oneway: textbook example; F = 1 gives p from betainc; separated groups give tiny p
r = anova_oneway({[1 2 3], [4 5 6]});                 % ssb = 13.5, ssw = 4, df (1, 4): F = 13.5
assert(r.df1 == 1 && r.df2 == 4 && abs(r.F - 13.5) < 1e-12);
assert(abs(r.p - 0.02131) < 1e-4);                    % F(1,4) = 13.5 -> p = 0.0213 (tables)
r = anova_oneway({[10 11 12], [100 101 102], [500 501 502]});
assert(r.p < 1e-6);

%% anova_oneway errors: one group, or no within-group freedom
for g = {{[1 2]}, {1, 2}}
    try, anova_oneway(g{1}); error('x:noThrow', 'no throw');
    catch e, assert(strcmp(e.identifier, 'anova_oneway:input')); end
end

%% decision_registry: ids unique, kinds known, every run_id is a recorded run
d = decision_registry();
assert(numel(unique({d.id})) == numel(d));
assert(all(ismember({d.kind}, {'seeds', 'grid', 'dose', 'identity', 'gamma_range', 'trace', 'rule_compare', 'angio_switch', 'boom_bust'})));
ids = unique([d.runs]);
assert(all(cellfun(@(id) exist(fullfile(root, 'results', 'runs', id, 'run_manifest.json'), 'file') == 2, ids)));

%% Figures render from synthetic observables (PNG + PDF), including a censored run and a run with no onset
t = (0:12:600)'; w = struct('duration_h', 200, 't_start_h', 100, 't_end_h', 300, 'D_mean_mm', 1.1, 'passes', true);
o = struct('run_id', 'a', 'status', 'completed', 'seed', 1, 'gamma', 3e-5, 'dx', 0.02, 't', t, 'D', 1 + t / 1000, ...
           'window', w, 'censored', false, 'onset_h', 400, 'l_onset', 3, 'D_end_mm', 1.6);
o(2) = o(1); o(2).seed = 2; o(2).window.duration_h = 260;
o(3) = o(1); o(3).gamma = 3e-4; o(3).censored = true; o(3).onset_h = NaN; o(3).window.t_end_h = 600;
out = tempname(); mkdir(out);
gate = struct('D_band_mm', [1 2], 'min_dormant_h', 200);
plot_seed_replicates(o(1:2), {'a', 'b'}, gate, fullfile(out, 's.png'));
plot_gamma_dose_response(o, {'a', 'b', 'c'}, fullfile(out, 'g.png'));
o2 = o(2); o2.D(30:end) = o2.D(30:end) + 0.01;
plot_fix_identity(o(1), o2, {'a', 'b'}, 348, fullfile(out, 'f.png'));
plot_gamma_literature_range([3e-5 1e-4], 3e-5, 3.7e-4, struct('name', {'x'}, 'gamma', {1.8e-4}), fullfile(out, 'l.png'));
tt = 0:0.5:20; n = numel(tt); A = ones(1, n); A(tt > 5) = 0.9; v = zeros(1, n); v(tt == 5) = 1;
an = 10 * ones(1, n); an(tt > 5 & tt <= 8) = 100; nc = zeros(1, n); nc(tt >= 11) = 50;
h = struct('t', num2cell(tt), 'A_closed', num2cell(A), 'A_enclosed', num2cell(A + v), 'N_anoxic', num2cell(an), 'N_nec', num2cell(nc));
ps = small_test_params(); cl = struct('pos', [0.5 0.5; 0.52 0.5], 'state', uint8([1; 2]), 'radius', 0.01 * [1; 1], 'sigma', [0; 0]);
ev = plot_void_collapse(h, struct('t', {0, 12}, 'cells', {cl, cl}), ps, fullfile(out, 'v.png'));
assert(ev.t_void == 5 && ev.void_mm2 == 1 && ev.void_next_mm2 == 0 && abs(ev.dA_closed + 0.1) < 1e-12);
assert(ev.anoxic_before == 10 && ev.anoxic_peak == 100 && ev.t_anoxic_peak == 5.5 && ev.dN_nec == 50);
h2 = h; for i = 1:n, h2(i).R_eff = 0.5; h2(i).A_enclosed = h2(i).A_closed; end
for i = 1:n, h(i).R_eff = 0.5 + tt(i) / 100; end
ec = plot_hole_rule_comparison(h, h2, {'a', 'b'}, fullfile(out, 'c.png'));
assert(ec(1).max_void_drop_mm2 == 1 && ec(2).max_void_drop_mm2 == 0 && ec(1).max_nec_gain_12h == 50 && ec(2).max_nec_gain_12h == 50);
assert(ec(1).hole_end_mm2 == 0 && abs(ec(1).D_end_mm - 1.4) < 1e-12 && ec(2).D_end_mm == 1);
tq = 0:12:48; mk = @(c, np) struct('t', num2cell(tq), 'N_prolif', num2cell(c), 'N_hyp', num2cell(0 * c), 'N_nec', num2cell(0 * c), ...
                                    'N_perfused_sprout_segments', num2cell(np));
hc = mk([10 10 12 14 16], 0 * tq); ha = mk([10 10 16 30 40], [0 2 5 9 3]);   % t_ref 12 h: control never exceeds 1.5x = 15 until 48 h
ea = plot_angio_switch({hc, hc}, {ha, hc}, {'c1', 'c2', 'a1', 'a2'}, 12, 1.5, fullfile(out, 'a.png'));
assert(ea(1).restart_ctl_h == 48 && ea(1).restart_ang_h == 24 && ea(2).restart_ang_h == 48);
e5 = plot_angio_switch(repmat({hc}, 1, 5), repmat({ha}, 1, 5), [arrayfun(@(i) sprintf('c%d', i), 1:5, 'uni', 0), arrayfun(@(i) sprintf('a%d', i), 1:5, 'uni', 0)], 12, 1.5, fullfile(out, 'a5.png'));
assert(isequal([e5.restart_ang_h], 24 * ones(1, 5)) && isequal([e5.restart_ctl_h], 48 * ones(1, 5)));   % 5 seeds wrap to 2 blocks of 3
ea = plot_angio_switch({hc}, {hc}, {'c', 'a'}, 12, 2, fullfile(out, 'a.png'));
assert(isinf(ea.restart_ctl_h) && isinf(ea.restart_ang_h));                  % never restarts: Inf
try
    plot_angio_switch({hc}, {ha}, {'c', 'a'}, 6, 1.5, fullfile(out, 'x.png')); error('no error');
catch err
    assert(strcmp(err.identifier, 'plot_angio_switch:t_ref'));
end
% plot_boom_bust, by hand: cells = prolif + nec = [100 100 650 1570 50 100 100 80] at t = 0:12:84.
% N_nec gains 600 (24 h) and 900 (36 h) > 500: one wave, onset 24 h. Falls > 10 %: 36->48 h (1570 -> 50) and 72->84 h
% (100 -> 80): busts at 48 and 84 h, losses 1 - 50/1570 and 0.2, lags 24 and 60 h. Without necrosis (cells = prolif):
% busts at 24, 48, 84 h and no wave, so every lag is NaN.
tb = 0:12:84; pb = [100 100 50 70 50 100 100 80];
hb = struct('t', num2cell(tb), 'N_prolif', num2cell(pb), 'N_hyp', num2cell(0 * tb), ...
    'N_nec', num2cell([0 0 600 1500 0 0 0 0]), 'N_perfused_sprout_segments', num2cell(0 * tb));
hb2 = hb; for j = 1:numel(hb2), hb2(j).N_nec = 0; end
eb = plot_boom_bust({hb', hb2}, {'b1', 'b2'}, 500, 0.1, fullfile(out, 'b.png'));    % column history accepted
assert(isequal(eb(1).wave_h, 24) && isequal(eb(1).bust_h, [48 84]) && isequal(eb(1).lag_h, [24 60]));
assert(max(abs(eb(1).bust_loss - [1 - 50 / 1570, 0.2])) < 1e-12);
assert(isempty(eb(2).wave_h) && isequal(eb(2).bust_h, [24 48 84]) && all(isnan(eb(2).lag_h)));
e5 = plot_boom_bust(repmat({hb}, 1, 5), arrayfun(@(i) sprintf('b%d', i), 1:5, 'uni', 0), 500, 0.1, fullfile(out, 'b5.png'));   % 5 seeds wrap to 2 blocks of 3
assert(isequal([e5.wave_h], 24 * ones(1, 5)));
for f = {'s', 'g', 'f', 'l', 'v', 'c', 'a', 'b', 'a5', 'b5'}
    assert(exist(fullfile(out, [f{1} '.png']), 'file') == 2 && exist(fullfile(out, [f{1} '.pdf']), 'file') == 2);
end
rmdir(out, 's');
