%% ========================================================================
% FILE:         tests/unit/test_plot_scaling_collapse.m
% ROLE:         Unit-test analysis/plot_scaling_collapse.m: returns the collapse fit and writes the figure, with a censored run drawn.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — pure unit test
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/plot_scaling_collapse.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'analysis'), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
repo = tempname(); mkdir(repo);
xs = {[3 5], [2.8 5.2], [2.6 5.4], [3 5]}; ps = {0.02, 0.02, 0.02, 0.005};
sp = struct('name', {'a', 'b', 'c', 'd'}, 'p_sprout', ps, 'x_parent', xs, ...
            'restart_h', {312, 360, 432, Inf}, 'perfused', true, 'crashed', false);
make_fake_sweep(repo, 's', sp);
w = warning('off', 'collect_sweep_results:unrecorded'); P = collect_sweep_results(repo, 's'); warning(w);
out = fullfile(repo, 'sc.png');
F = plot_scaling_collapse(P, out);
assert(F.n == 3 && isfinite(F.a) && isfinite(F.b));
assert(exist(out, 'file') == 2 && exist(strrep(out, '.png', '.pdf'), 'file') == 2);
rmdir(repo, 's');
