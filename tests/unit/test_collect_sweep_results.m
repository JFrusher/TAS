%% ========================================================================
% FILE:         tests/unit/test_collect_sweep_results.m
% ROLE:         Unit-test analysis/collect_sweep_results.m: groups, gap, regime, switch delay, crashed runs, unrecorded jobs and the empty error.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — pure unit test
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/collect_sweep_results.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'analysis'), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
repo = tempname(); mkdir(repo);
sp = struct('name', {'a', 'b', 'c'}, 'p_sprout', {0.02, 0.02, 0}, 'x_parent', {[3 5], [2.5 5.5], [3 5]}, ...
            'restart_h', {408, Inf, 480}, 'perfused', {true, true, false}, 'crashed', {false, true, false});
make_fake_sweep(repo, 's', sp);
w = warning('off', 'collect_sweep_results:unrecorded');
P = collect_sweep_results(repo, 's');
warning(w);
assert(numel(P) == 3);                                                % unrecorded job skipped
assert(strcmp(P(1).regime.label, 'VASCULAR_BREAKOUT') && P(1).dt_switch_h == 408 - 288 && ~P(1).crashed);
assert(abs(P(1).gap_mm - (1 - 0.5)) < 1e-12 && abs(P(2).gap_mm - 1.0) < 1e-12);
assert(strcmp(P(2).regime.label, 'ABORTED_OSCILLATORY') && isinf(P(2).dt_switch_h) && P(2).crashed);
assert(strcmp(P(3).regime.label, 'AVASCULAR_RESTART') && P(3).X_switch == 0);
g = P(1).groups; assert(abs(P(1).X_switch - g.Pi_VEGF * exp(-0.5 / g.ell_V)) < 1e-12);
try, collect_sweep_results(repo, 'none'); error('no error');
catch e, assert(strcmp(e.identifier, 'collect_sweep_results:empty')); end
rmdir(repo, 's');
