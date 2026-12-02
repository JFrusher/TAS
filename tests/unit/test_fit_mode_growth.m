%% ========================================================================
% FILE:         tests/unit/test_fit_mode_growth.m
% ROLE:         Unit-test analysis/fit_mode_growth.m: exact rates and amplitudes of synthetic exponentials, and both error paths.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — pure unit test
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/fit_mode_growth.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'analysis'), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
t = 0:12:240; a0 = [0.01; -0.02; 0.005]; e0 = [1e-3; 5e-2; 2e-3];
A = (e0 .* exp(a0 .* (t - 48)))';
[a, eps0] = fit_mode_growth(t, A, [48 120]);
assert(max(abs(a - a0)) < 1e-12 && max(abs(eps0 ./ e0 - 1)) < 1e-10);
try, fit_mode_growth(t, A, [48 60]); error('no error');
catch e, assert(strcmp(e.identifier, 'fit_mode_growth:window')); end
A(6, 2) = 0;
try, fit_mode_growth(t, A, [48 120]); error('no error');
catch e, assert(strcmp(e.identifier, 'fit_mode_growth:zero')); end
