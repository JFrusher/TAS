%% ========================================================================
% FILE:         tests/unit/test_get_boot_id.m
% ROLE:         Unit-test src/sweeps/get_boot_id.m on the machine running the suite.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/sweeps/get_boot_id.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ASSUMPTIONS:  Only the branch of the current platform runs; the other is exercised by
%               experiments/check_run_machine.m on that platform.
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')));

%% Same id within one boot, non-empty
a = get_boot_id(); b = get_boot_id();
assert(ischar(a) && ~isempty(a) && strcmp(a, b));
fprintf('get_boot_id: %s\n', a);
