function a = is_job_alive(pid, job_file)
%% ========================================================================
% FILE:         src/sweeps/is_job_alive.m
% ROLE:         Report whether a process id is alive and is the worker running a given job file.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — orchestration utility
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   pid from Octave's system(..., 'async') in experiments/run_phase_sweep.m
%   - Downstream Callers:experiments/run_phase_sweep.m, experiments/check_run_machine.m
%   - Coupled Modules:   src/sweeps/start_worker.m (the pid it checks), src/sweeps/get_boot_id.m
%   - Verification Test: tests/unit/test_is_job_alive.m
%
% INPUTS:       pid — positive integer; job_file — path that appears in the worker's command line
% OUTPUTS:      a — true if process pid exists and its command line contains job_file
% ASSUMPTIONS:  Checking the command line, not just the pid, keeps a pid reused after a restart (run 50's became
%               the sweep driver's) from looking like the job. Linux/macOS: ps; Windows: PowerShell CIM query.
% ========================================================================
if ispc()
    [~, out] = system(sprintf('powershell -NoProfile -Command "(Get-CimInstance Win32_Process -Filter ''ProcessId=%d'').CommandLine"', pid));
else
    [~, out] = system(sprintf('ps -p %d -o args=', pid));
end
a = ~isempty(strfind(out, job_file));
end
