function release = acquire_dir_lock(lock_dir, timeout_s)
%% ========================================================================
% FILE:         src/sweeps/acquire_dir_lock.m
% ROLE:         Take an inter-process lock by creating a directory, waiting until it is free; return its release.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — provenance utility (directory creation is atomic: java.io.File.mkdir fails if the directory exists)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   none
%   - Downstream Callers:experiments/record_run.m (one record at a time when runs finish in parallel)
%   - Coupled Modules:   experiments/run_phase_sweep.m (the parallel runs it serialises)
%   - Verification Test: tests/unit/test_acquire_dir_lock.m, tests/science/test_phase_sweep_parallel.m
%
% INPUTS:       lock_dir — directory whose existence is the lock; timeout_s [s] — wait limit
% OUTPUTS:      release — onCleanup object; the lock is released when it is cleared or goes out of scope
% ASSUMPTIONS:  A lock left by a killed process is not broken automatically: the wait times out with an
%               error naming the directory, so a stale lock is removed by hand after checking no run holds it.
% ========================================================================
f = javaObject('java.io.File', lock_dir);
t0 = tic;
while ~f.mkdir()
    if toc(t0) > timeout_s
        error('acquire_dir_lock:timeout', 'Lock %s still held after %g s (stale? remove it if no run is recording).', lock_dir, timeout_s);
    end
    pause(0.5);
end
release = onCleanup(@() rmdir(lock_dir));
end
