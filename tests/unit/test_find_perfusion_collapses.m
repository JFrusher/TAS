%% ========================================================================
% FILE:         tests/unit/test_find_perfusion_collapses.m
% ROLE:         Unit test of analysis/find_perfusion_collapses.m: onsets, recovery inside one collapse, guard, errors.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — event detector test
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/find_perfusion_collapses.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   analysis/evidence_baseline_boom_bust.m
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(root, 'analysis'));

%% Two separate collapses, by hand: below half of the 3-sample-back maximum at samples 4-5 and 8
assert(isequal(find_perfusion_collapses([100 100 100 40 30 100 100 20], 3, 0.5, 50), [4 8]));

%% A recovery from zero stays inside one collapse; column input accepted
% Sample 6 (250) is still below half of the 600 in its window, so the collapse goes on. A guard on n (n >= 200)
% instead of on the window maximum would end the collapse at samples 4-5 (n = 0) and start a second one at 6.
assert(isequal(find_perfusion_collapses([600; 600; 0; 0; 0; 250; 400; 600], 4, 0.5, 200), 3));

%% A network below n_min never collapses
assert(isempty(find_perfusion_collapses([100 10 100], 2, 0.5, 200)));

%% Errors
try, find_perfusion_collapses([1 2 3], 2, 1, 0); error('no error'); catch e, assert(strcmp(e.identifier, 'find_perfusion_collapses:frac')); end
try, find_perfusion_collapses([1 2 3], 0, 0.5, 0); error('no error'); catch e, assert(strcmp(e.identifier, 'find_perfusion_collapses:win')); end
try, find_perfusion_collapses([1 2 3], 1.5, 0.5, 0); error('no error'); catch e, assert(strcmp(e.identifier, 'find_perfusion_collapses:win')); end
