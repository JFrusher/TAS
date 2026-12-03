%% ========================================================================
% FILE:         tests/science/test_phase_sweep_parallel.m
% ROLE:         Integration check of the parallel sweep: 3 jobs on 2 workers each record once, with distinct run_ids,
%               no lost run_log rows, no stale lock; a rerun relaunches nothing; changed params are refused.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — orchestration / provenance check
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   experiments/run_phase_sweep.m, experiments/run_sweep_job.m, experiments/record_run.m,
%                        src/sweeps/acquire_dir_lock.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   tests/science/test_checkpoint_resume.m (same temporary-repository pattern)
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'experiments'), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
repo = tempname(); mkdir(fullfile(repo, 'docs')); mkdir(fullfile(repo, 'results', 'runs'));
fid = fopen(fullfile(repo, 'docs', 'EXPERIMENT_LOG.md'), 'w'); fprintf(fid, '# Log\n\n## Entries\n'); fclose(fid);
assert(system(sprintf('cd "%s" && git init -q && dvc init -q && git add -A && git -c user.name=t -c user.email=t@t commit -q -m init', repo)) == 0, 'needs git + dvc');

p = small_test_params(); p.time.t_end = 24; p.time.snapshot_interval = 12; p.time.save_interval = 12;
jobs = struct('name', {'s1', 's2', 's3'}, 'params', {p, p, p});
for k = 1:3, jobs(k).params.seed = uint32(k); end
out = run_phase_sweep('t', 'parallel recording keeps every run', jobs, 2, repo);
assert(all(strcmp({out.status}, 'done')), 'a job did not finish');
ids = {out.run_id};
assert(numel(unique(ids)) == 3 && all(~cellfun(@isempty, ids)));
T = read_run_log(fullfile(repo, 'results', 'run_log.csv'));
assert(numel(T) == 3, 'run_log lost or duplicated rows: %d', numel(T));
assert(exist(fullfile(repo, 'results', '.record.lock'), 'dir') == 0, 'stale lock');
for k = 1:3, assert(exist(fullfile(repo, 'results', 'runs', ids{k}, 'snapshots.mat'), 'file') == 2); end

out2 = run_phase_sweep('t', 'parallel recording keeps every run', jobs, 2, repo);   % rerun: nothing to do
assert(isequal({out2.run_id}, ids));
lg = fileread(fullfile(repo, 'results', 'sweeps', 't', 's1.log'));
assert(numel(strfind(lg, '== LAUNCH')) == 1, 'a finished job was relaunched');

ud = fullfile(repo, 'results', 'sweeps', 'u'); mkdir(ud);   % a job left by a container restart
fid = fopen(fullfile(ud, 's1.log'), 'w'); fprintf(fid, repmat('== LAUNCH 2026-01-01T00:00:00Z boot=old\n', 1, 3)); fclose(fid);
fid = fopen(fullfile(ud, 's1.pid'), 'w'); fprintf(fid, '%d', getpid()); fclose(fid);   % pid now reused by a live, unrelated process
out3 = run_phase_sweep('u', 'a restart neither blocks nor fails a job', jobs(1), 1, repo);
assert(strcmp(out3.status, 'done'), 'stale pid or earlier-boot launches stopped the job');

jobs(1).params.seed = uint32(9);
try
    run_phase_sweep('t', 'x', jobs, 2, repo); error('no error');
catch e
    assert(strcmp(e.identifier, 'run_phase_sweep:changed'));
end
fprintf('Parallel sweep: 3 runs on 2 workers recorded once each (%s); restart-left job resumed\n', strjoin(ids, ', '));
rmdir(repo, 's');
