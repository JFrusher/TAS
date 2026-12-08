%% ========================================================================
% FILE:         tests/unit/test_is_job_alive.m
% ROLE:         Unit-test src/sweeps/is_job_alive.m on the machine running the suite.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/sweeps/is_job_alive.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ASSUMPTIONS:  Only the branch of the current platform runs; the other is exercised by
%               experiments/check_run_machine.m on that platform.
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')));
job = [tempname() '_job.mat'];

%% A live process whose command line names the job is alive; the same pid with another job file is not
pid = system(sprintf('sleep 20 # %s', job), false, 'async');
assert(is_job_alive(pid, job), 'live worker not seen');
assert(~is_job_alive(pid, [tempname() '_other.mat']), 'reused pid taken for the job');

%% This Octave (alive, unrelated) is not the job; a dead pid is not alive
assert(~is_job_alive(getpid(), job));
kill(pid, 9); waitpid(pid);
assert(~is_job_alive(pid, job), 'dead worker seen as alive');
fprintf('is_job_alive: live, reused and dead pids classified\n');
