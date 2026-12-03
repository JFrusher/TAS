function ok = check_run_machine()
%% ========================================================================
% FILE:         experiments/check_run_machine.m
% ROLE:         Check that this computer can run recorded sweeps, and say what is missing.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — environment check
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   this repository; git, dvc and Octave on the machine
%   - Downstream Callers:the researcher, once per machine (docs/RUN_ON_WINDOWS.md)
%   - Coupled Modules:   experiments/run_phase_sweep.m (same launcher), src/sweeps/start_worker.m, src/sweeps/get_boot_id.m,
%                        src/sweeps/is_job_alive.m, analysis/export_figure.m
%   - Verification Test: tests/science/test_phase_sweep_parallel.m (same launch path, Linux)
%
% INPUTS:       none (run from anywhere: >> addpath('<repo>/experiments'); check_run_machine)
% OUTPUTS:      ok — true if every check passed; one PASS/FAIL line per check is printed
% ASSUMPTIONS:  Runs nothing that is recorded and writes only to tempdir.
% ========================================================================
root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'analysis'));
ok = true;
ok = report('GNU Octave >= 8', exist('OCTAVE_VERSION', 'builtin') && compare_versions(OCTAVE_VERSION, '8.0.0', '>='), version()) && ok;
[st, out] = system('git --version'); ok = report('git on PATH', st == 0, out) && ok;
[st, out] = system(sprintf('git -C "%s" rev-parse --short HEAD', root)); ok = report('repository is a git checkout', st == 0, out) && ok;
[st, out] = system('dvc --version'); ok = report('dvc on PATH', st == 0, out) && ok;
here = pwd(); cd(root); [st, out] = system('dvc remote list'); cd(here);
ok = report('DVC remote set (docs/RUN_RECORDS.md)', st == 0 && ~isempty(strtrim(out)), out) && ok;
try, b = get_boot_id(); good = true; catch e, b = e.message; good = false; end
ok = report('boot id readable', good, b) && ok;
ok = report('worker launch and pid check', check_worker(root), '') && ok;
if ok, fprintf('\nThis machine can run sweeps.\n'); else, fprintf('\nFix the FAIL lines above, then run this again.\n'); end
end

function good = check_worker(root)
% Start a worker through the runner's own launcher; it reports its BLAS threads, prints a figure without a window
% system, then waits so the pid check can find it.
png = [tempname() '_check.png']; log = [png '.log'];
cmd = sprintf('addpath(''%s''); disp([''OMP='' getenv(''OMP_NUM_THREADS'')]); f = figure(''visible'', ''off''); plot(1:3); export_figure(f, ''%s''); pause(30)', ...
              fullfile(root, 'analysis'), png);
pid = start_worker(cmd, log);
t0 = tic(); seen = false;
while toc(t0) < 25 && ~exist(png, 'file')
    seen = seen || is_job_alive(pid, png); pause(1);
end
seen = seen || is_job_alive(pid, png);
one = ~isempty(strfind(read_log(log), 'OMP=1'));
report('  worker seen alive by its pid', seen, sprintf('pid %d', pid));
report('  worker printed a figure (no window system)', exist(png, 'file') == 2, read_log(log));
report('  worker runs one BLAS thread (OMP_NUM_THREADS=1)', one, read_log(log));
good = seen && exist(png, 'file') == 2 && one;
end

function s = read_log(p)
s = '';
if exist(p, 'file'), s = fileread(p); end
end

function good = report(what, good, detail)
if good, mark = 'PASS'; else, mark = 'FAIL'; end
fprintf('%s  %s', mark, what);
if ~good && ~isempty(strtrim(detail)), fprintf('  (%s)', strtrim(detail)); end
fprintf('\n');
end
