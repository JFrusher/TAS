function pid = start_worker(cmd, log_file)
%% ========================================================================
% FILE:         src/sweeps/start_worker.m
% ROLE:         Start one background Octave worker on a command, appending its output to a log, and return its pid.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — process orchestration
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   caller-built Octave command; this Octave's install (OCTAVE_HOME)
%   - Downstream Callers:experiments/run_phase_sweep.m, experiments/check_run_machine.m
%   - Coupled Modules:   src/sweeps/is_job_alive.m (finds the worker again by pid and command line)
%   - Verification Test: tests/unit/test_start_worker.m
%
% INPUTS:       cmd — Octave code for --eval, without double quotes or percent signs; log_file — path appended to
% OUTPUTS:      pid — process id of the shell that runs the worker (sh on Linux, cmd.exe on Windows); its command
%               line contains cmd
% ASSUMPTIONS:  GNU Octave only: system(..., 'async') returns the pid. The command goes inside one pair of double
%               quotes, so it must not contain any; cmd.exe expands %name% even inside quotes, so no percent signs.
%               Sets OMP_NUM_THREADS = OPENBLAS_NUM_THREADS = 1 in this process, so each worker inherits one BLAS
%               thread (the caller's own BLAS is pinned too).
% ========================================================================
if any(cmd == '"') || any(cmd == '%')
    error('start_worker:cmd', 'Worker command must not contain double quotes or percent signs: %s', cmd);
end
exe = sprintf('"%s" --no-gui --no-window-system -q --eval', fullfile(OCTAVE_HOME(), 'bin', 'octave-cli'));   % no window system: fltk cannot print invisible figures
setenv('OMP_NUM_THREADS', '1'); setenv('OPENBLAS_NUM_THREADS', '1');
pid = system(sprintf('%s "%s" >> "%s" 2>&1', exe, cmd, log_file), false, 'async');
end
