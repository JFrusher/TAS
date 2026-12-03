%% ========================================================================
% FILE:         tests/unit/test_start_worker.m
% ROLE:         Unit-test src/sweeps/start_worker.m: the worker runs, logs, inherits one BLAS thread, is found by pid,
%               and bad commands are refused.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/sweeps/start_worker.m, src/sweeps/is_job_alive.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(root, 'src', 'sweeps'));
tag = [tempname() '_worker']; log = [tag '.log'];
setenv('OMP_NUM_THREADS', '8');                                         % start_worker must override this

%% The worker runs the command, sees one BLAS thread, and is found alive by its pid while it waits
pid = start_worker(sprintf('disp([''OMP='' getenv(''OMP_NUM_THREADS'') '' BLAS='' getenv(''OPENBLAS_NUM_THREADS'')]); pause(10); disp(''%s'')', ...
                           strrep(tag, '%', '')), log);
t0 = tic(); txt = '';
while toc(t0) < 8 && isempty(strfind(txt, 'OMP='))
    pause(0.5); if exist(log, 'file'), txt = fileread(log); end
end
assert(~isempty(strfind(txt, 'OMP=1 BLAS=1')), 'worker did not log one BLAS thread: %s', txt);
assert(is_job_alive(pid, tag), 'worker not found by pid %d', pid);
assert(strcmp(getenv('OMP_NUM_THREADS'), '1'), 'caller environment not set');
t0 = tic();
while toc(t0) < 20 && is_job_alive(pid, tag), pause(0.5); end
assert(~is_job_alive(pid, tag), 'worker still alive after its command ended');
assert(~isempty(strfind(fileread(log), tag)), 'worker output after the wait missing from the log');

%% Commands that the shell would corrupt are refused
for bad = {'disp("x")', 'disp(''100%'')'}
    try, start_worker(bad{1}, log); error('no error'); catch e, assert(strcmp(e.identifier, 'start_worker:cmd'), e.message); end
end
delete(log);
fprintf('start_worker: launch, log, BLAS threads, pid lookup and refused commands pass\n');
