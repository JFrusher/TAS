%% ========================================================================
% FILE:         tests/unit/test_plot_phase_diagram.m
% ROLE:         Unit-test analysis/plot_phase_diagram.m: majority label, agreement and seed count per grid point; figure files written.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — pure unit test
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/plot_phase_diagram.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'analysis'), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
repo = tempname(); mkdir(repo);
sp = struct('name', {'a1', 'a2', 'a3', 'b1'}, 'p_sprout', {0.02, 0.02, 0.02, 0.04}, 'x_parent', {[3 5], [3 5], [3 5], [3 5]}, ...
            'restart_h', {408, 408, Inf, 400}, 'perfused', {true, true, true, true}, 'crashed', false);
make_fake_sweep(repo, 's', sp);
w = warning('off', 'collect_sweep_results:unrecorded'); P = collect_sweep_results(repo, 's'); warning(w);
out = fullfile(repo, 'pd.png');
M = plot_phase_diagram(P, @(p) p.params.vasc.p_sprout / p.params.vasc.K_v, @(p) p.gap_mm / p.groups.ell_V, ...
                       'p_{sprout}/K_v [1/h]', 'gap g/\ell_V [-]', out);
assert(numel(M) == 2 && M(1).n == 3 && strcmp(M(1).label, 'VASCULAR_BREAKOUT') && abs(M(1).agree - 2/3) < 1e-12);
assert(M(2).n == 1 && M(2).agree == 1);
assert(exist(out, 'file') == 2 && exist(strrep(out, '.png', '.pdf'), 'file') == 2);
rmdir(repo, 's');
