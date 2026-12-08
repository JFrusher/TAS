%% ========================================================================
% FILE:         tests/unit/test_acquire_dir_lock.m
% ROLE:         Unit-test src/sweeps/acquire_dir_lock.m: take, release, and the timeout error on a held lock.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — pure unit test
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/sweeps/acquire_dir_lock.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   tests/science/test_phase_sweep_parallel.m
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(root, 'src', 'sweeps'));
lk = [tempname() '.lock'];
r = acquire_dir_lock(lk, 5);
assert(exist(lk, 'dir') == 7);
try
    acquire_dir_lock(lk, 1); error('no error');                % held: waits, then times out
catch e
    assert(strcmp(e.identifier, 'acquire_dir_lock:timeout'));
end
clear r;
assert(exist(lk, 'dir') == 0);                                  % released on clear
r = acquire_dir_lock(lk, 1); clear r;                           % free again
assert(exist(lk, 'dir') == 0);
