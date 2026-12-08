%% ========================================================================
% FILE:         tests/unit/test_classify_switch_regime.m
% ROLE:         Unit-test every branch of src/metrics/classify_switch_regime.m on hand-built histories.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — pure unit test
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/metrics/classify_switch_regime.m, config/default_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'));
p = default_params(); p.regime.t_ref_h = 288;  % pinned: the hand-built histories below are laid out around 288 h
t = 0:12:600;                                 % 288 h is sample 25
mk = @(N, S) struct('t', num2cell(t), 'N_prolif', num2cell(N), 'N_hyp', 0, 'N_nec', 0, 'N_perfused_sprout_segments', num2cell(S));
flat = 1000 * ones(size(t)); none = zeros(size(t)); some = ones(size(t));

r = classify_switch_regime(mk(flat, none), p);
assert(strcmp(r.label, 'DORMANT_PLATEAU') && r.N_ref == 1000 && isinf(r.t_restart_h) && r.n_crashes == 0 && ~r.perfused);

grow = flat; grow(t > 400) = 1000 + 20 * (t(t > 400) - 400);    % 1.5x passed at t = 425 -> first sample 432 h
r = classify_switch_regime(mk(grow, none), p);
assert(strcmp(r.label, 'AVASCULAR_RESTART') && r.t_restart_h == 432);

r = classify_switch_regime(mk(grow, some), p);
assert(strcmp(r.label, 'VASCULAR_BREAKOUT') && r.perfused && r.n_crashes == 0);

bb = grow; bb(t == 480) = 0.8 * bb(t == 468); bb(t == 492) = 0.85 * bb(t == 480);   % one crash, two falling samples
bb(t == 540) = 0.5 * bb(t == 528);                                                 % second crash
r = classify_switch_regime(mk(bb, some), p);
assert(r.n_crashes == 2 && strcmp(r.label, 'ABORTED_OSCILLATORY'));             % crashes abort even if cells end high
p1 = p; p1.regime.min_crashes = 3;
assert(strcmp(classify_switch_regime(mk(bb, some), p1).label, 'VASCULAR_BREAKOUT'));

low = flat; low(t > 400) = 1800;                                  % restarted but never held above 2x
r = classify_switch_regime(mk(low, some), p);
assert(strcmp(r.label, 'ABORTED_OSCILLATORY') && isfinite(r.t_restart_h));
r = classify_switch_regime(mk(flat, some), p);                    % perfused, no restart
assert(strcmp(r.label, 'ABORTED_OSCILLATORY') && isinf(r.t_restart_h));

h = mk(flat, none); h(1).N_hyp = 7; h(25).N_nec = 10;              % all three states count
assert(classify_switch_regime(h, p).N_ref == 1010);

p2 = p; p2.regime.t_ref_h = 290;
try
    classify_switch_regime(mk(flat, none), p2); error('no error');
catch e
    assert(strcmp(e.identifier, 'classify_switch_regime:tref'));
end
