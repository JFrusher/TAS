function out = run_phase_sweep(sweep_name, hypothesis, jobs, n_workers, root)
%% ========================================================================
% FILE:         experiments/run_phase_sweep.m
% ROLE:         Run a list of parameter jobs as parallel worker processes, each recorded by run_snapshot_series; resumable.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — orchestration (docs/PERFORMANCE_PLAN.md decisions: parallel processes, 1 BLAS thread per run,
%     a lock around recording)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   jobs built from config/default_params.m (later config/sweep_grid_config.m)
%   - Downstream Callers:top level (researcher), the session watchdog (rerun to resume after a restart)
%   - Coupled Modules:   experiments/run_sweep_job.m (worker), experiments/run_snapshot_series.m, src/sweeps/get_boot_id.m,
%                        src/sweeps/is_job_alive.m,
%                        experiments/record_run.m (holds results/.record.lock), src/sweeps/code_changed_since.m
%   - Verification Test: tests/science/test_phase_sweep_parallel.m
%
% INPUTS:       sweep_name — folder name under results/sweeps/; hypothesis — stated once for the sweep, each run
%               gets "<hypothesis> [job <name>]"; jobs — struct array (name, params); n_workers — parallel
%               processes; root — repo (default: this repo)
% OUTPUTS:      out — struct array (name, status 'done'|'failed', run_id), one per job, in job order
% ASSUMPTIONS:  Re-entrant: a job is done when its log holds the runner's final "NEXT:" line (completed or
%               crash-recorded); running while its pid is alive and that process names the job's file (a pid
%               reused after a restart does not count); otherwise relaunched (the run resumes from its
%               checkpoint) up to max_launch times within one boot, then marked failed. Launches are tagged with the
%               boot id (src/sweeps/get_boot_id.m): a restart kills every job, so it does not count against max_launch.
%               Octave only (Linux or Windows): workers start through system(..., 'async'), which returns their pid;
%               OMP/OpenBLAS threads are set to 1 in the environment the workers inherit. Rerunning with the same arguments after a
%               container restart resumes the sweep. Job files are written once: a rerun with other params errors.
% ========================================================================
max_launch = 3;
here = fileparts(mfilename('fullpath'));
if nargin < 5, root = fileparts(here); end
addpath(genpath(fullfile(fileparts(here), 'src')));
if ~ischar(hypothesis) || isempty(strtrim(hypothesis))
    error('run_phase_sweep:hypothesis', 'State a hypothesis before running.');
end
if code_changed_since(root, 'HEAD', {'src', 'config', 'experiments'})
    error('run_phase_sweep:dirty', 'Commit the simulation code (src, config, experiments) before a sweep.');
end
sd = fullfile(root, 'results', 'sweeps', sweep_name);
if ~exist(sd, 'dir'), mkdir(sd); end
n = numel(jobs);
f = @(k, ext) fullfile(sd, [jobs(k).name ext]);
for k = 1:n
    params = jobs(k).params;
    if exist(f(k, '.mat'), 'file')
        old = load(f(k, '.mat'));
        if ~isequal(old.params, params)
            error('run_phase_sweep:changed', 'Job %s exists with other params; use a new sweep_name.', jobs(k).name);
        end
    else
        J = struct('hypothesis', sprintf('%s [job %s]', hypothesis, jobs(k).name), 'params', params, 'root', root);
        save(f(k, '.mat'), '-struct', 'J', '-v7');
    end
end
if ~exist('OCTAVE_VERSION', 'builtin')
    error('run_phase_sweep:octave', 'Parallel sweeps need GNU Octave (async worker launch).');
end
exe = sprintf('"%s" --no-gui --no-window-system -q --eval', fullfile(OCTAVE_HOME(), 'bin', 'octave-cli'));   % no window system: fltk cannot print invisible figures
setenv('OMP_NUM_THREADS', '1'); setenv('OPENBLAS_NUM_THREADS', '1');   % one BLAS thread per worker, inherited
boot = get_boot_id();
status = repmat({'pending'}, 1, n);
while any(strcmp(status, 'pending') | strcmp(status, 'running'))
    for k = 1:n
        log = read_text(f(k, '.log'));
        if ~isempty(strfind(log, 'NEXT:')), status{k} = 'done';
        elseif exist(f(k, '.pid'), 'file') && is_job_alive(str2double(fileread(f(k, '.pid'))), f(k, '.mat'))
            status{k} = 'running';
        elseif numel(strfind(log, ['boot=' boot])) >= max_launch, status{k} = 'failed';
        else, status{k} = 'pending';
        end
    end
    for k = find(strcmp(status, 'pending'), max(0, n_workers - nnz(strcmp(status, 'running'))))
        cmd = sprintf('addpath(''%s''); run_sweep_job(''%s'')', here, f(k, '.mat'));
        fid = fopen(f(k, '.log'), 'a'); fprintf(fid, '== LAUNCH %s boot=%s\n', datestr(now(), 'yyyy-mm-ddTHH:MM:SS'), boot); fclose(fid);
        pid = system(sprintf('%s "%s" >> "%s" 2>&1', exe, cmd, f(k, '.log')), false, 'async');
        fid = fopen(f(k, '.pid'), 'w'); fprintf(fid, '%d', pid); fclose(fid);
        status{k} = 'running';
        fprintf('launched %s\n', jobs(k).name);
    end
    if any(strcmp(status, 'running')), pause(10); end
end
out = struct('name', {jobs.name}, 'status', status, 'run_id', '');
for k = 1:n
    tok = regexp(read_text(f(k, '.log')), 'run (\d{8}T\d{6}Z_[0-9a-f]{8})', 'tokens', 'once');
    if ~isempty(tok), out(k).run_id = tok{1}; end
end
fprintf('sweep %s: %d done, %d failed\n', sweep_name, nnz(strcmp(status, 'done')), nnz(strcmp(status, 'failed')));
end

function s = read_text(p)
s = '';
if exist(p, 'file'), s = fileread(p); end
end
