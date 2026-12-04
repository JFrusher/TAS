%% ========================================================================
% FILE:         tests/science/test_checkpoint_resume.m
% ROLE:         Verify that a recorded run killed mid-way (kill -9, as a container restart does) and relaunched
%               resumes from its checkpoint and ends bitwise equal to the same run left uninterrupted.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — reproducibility check (CLAUDE.md §4: identical params + seed give bitwise-identical trajectories)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   experiments/{run_snapshot_series, save_checkpoint}.m,
%                        tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   experiments/record_run.m (records both runs in a throwaway Git+DVC repo)
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
dirs = {fullfile(root, 'experiments'), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers')};
addpath(genpath(fullfile(root, 'src')), dirs{:});
repo = tempname(); mkdir(fullfile(repo, 'docs')); mkdir(fullfile(repo, 'results', 'runs'));
fid = fopen(fullfile(repo, 'docs', 'EXPERIMENT_LOG.md'), 'w'); fprintf(fid, '# Log\n\n## Entries\n'); fclose(fid);
gitc = @(args) system(sprintf('cd "%s" && %s', repo, args));
assert(gitc('git init -q && dvc init -q && git add -A && git -c user.name=t -c user.email=t@t commit -q -m init') == 0, 'needs git + dvc');
commit_all = @() gitc('git add -A && git -c user.name=t -c user.email=t@t commit -q -m rec');
rows = @() read_run_log(fullfile(repo, 'results', 'run_log.csv'));
setp = 'p = small_test_params(); p.time.t_end = 48; p.time.snapshot_interval = 4; p.time.save_interval = 2;';
eval(setp);                                                            % fixed text from this file: both processes build identical params
ck_dir = fullfile(repo, 'results', 'checkpoints');

% A: uninterrupted reference.
idA = run_snapshot_series('reference', p, repo); commit_all();
assert(numel(dir(fullfile(ck_dir, '*.mat'))) == 0);                   % deleted once recorded
pause(1.1);                                                            % distinct second-resolution run_id

% B: launched in its own Octave, killed with SIGKILL after its second checkpoint, then relaunched here.
cmd = sprintf('addpath(''%s'', ''%s'', ''%s''); %s run_snapshot_series(''resumed'', p, ''%s'');', dirs{:}, setp, repo);
assert(system(sprintf('octave-cli --no-gui -q --eval "%s" > "%s.log" 2>&1 &', cmd, repo)) == 0);
t0 = tic; k = [];
while isempty(k) || k < 2 * round(p.time.snapshot_interval / p.time.dt_bio)
    assert(toc(t0) < 600, 'test_checkpoint_resume: no second checkpoint within 600 s');
    pause(0.2);
    f = dir(fullfile(ck_dir, '*.mat'));
    if ~isempty(f)
        try, L = load(fullfile(ck_dir, f(1).name), 'k'); k = L.k; catch, end   % replaced while reading: try again
    end
end
system(sprintf('pkill -9 -f "[%c]%s"', repo(1), repo(2:end)));      % B's command line holds the repo path; [/] keeps pkill's own shell out
pause(1);
assert(numel(rows()) == 1, 'B finished before it was killed; lengthen t_end');
fid = fopen(fullfile(repo, 'docs', 'note.md'), 'w'); fprintf(fid, 'docs-only commit\n'); fclose(fid);
gitc('git add docs && git -c user.name=t -c user.email=t@t commit -q -m docs');   % run 46: a docs commit must not orphan the checkpoint
out = evalc('idB = run_snapshot_series(''resumed'', p, repo);');
assert(~isempty(strfind(out, 'Resuming from checkpoint')), 'relaunch did not resume');
assert(numel(dir(fullfile(ck_dir, '*.mat'))) == 0);

A = load(fullfile(repo, 'results', 'runs', idA, 'snapshots.mat'));
B = load(fullfile(repo, 'results', 'runs', idB, 'snapshots.mat'));
assert(isequal(A.results.history, B.results.history), 'history differs after resume');
assert(isequal(A.results.snapshots, B.results.snapshots), 'snapshots differ after resume');
assert(isequal(A.results.final_state, B.results.final_state), 'final state differs after resume');
fprintf('Checkpoint resume: killed at step %d, resumed run bitwise equal over %d snapshots\n', k, numel(A.results.snapshots));
rmdir(repo, 's'); delete([repo '.log']);
