%% ========================================================================
% FILE:         tests/unit/test_fit_switch_collapse.m
% ROLE:         Unit-test analysis/fit_switch_collapse.m: exact recovery of a/X + b, the variance measure, and the too-few error.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — pure unit test
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/fit_switch_collapse.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'analysis'), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
X = [0.5 1 2 4 8 16]; dt = 300 ./ X + 40;
F = fit_switch_collapse(X, dt);
assert(abs(F.a - 300) < 1e-9 && abs(F.b - 40) < 1e-9 && abs(F.quality - 1) < 1e-12 && F.n == 6 && F.supported);
F = fit_switch_collapse([X 3], [dt Inf]);                            % no restart: censored, left out
assert(F.n == 6);
rng(1, 'twister'); F = fit_switch_collapse(X, dt + 200 * randn(size(dt)));
assert(F.quality < 0.8 && ~F.supported);                              % noise swamps the law
try
    fit_switch_collapse([1 2], [3 4]); error('no error');
catch e
    assert(strcmp(e.identifier, 'fit_switch_collapse:few'));
end
