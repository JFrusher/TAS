%% ========================================================================
% FILE:         tests/unit/test_run_snapshot_series.m
% ROLE:         Check that recorded runs write a complete record whether they finish or crash, and that crashes stay loud.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — record-keeping test
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   experiments/{run_snapshot_series, run_baseline_demo, record_run}.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   tests/unit/test_run_records_integrity.m
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'analysis'), ...
        fullfile(root, 'experiments'), fullfile(root, 'tests', 'helpers'));
repo = tempname(); mkdir(fullfile(repo, 'docs')); mkdir(fullfile(repo, 'results', 'runs'));
fid = fopen(fullfile(repo, 'docs', 'EXPERIMENT_LOG.md'), 'w'); fprintf(fid, '# Log\n\n## Entries\n'); fclose(fid);
gitc = @(args) system(sprintf('cd "%s" && %s', repo, args));
assert(gitc('git init -q && dvc init -q && git add -A && git -c user.name=t -c user.email=t@t commit -q -m init') == 0, 'needs git + dvc');
commit_all = @() gitc('git add -A && git -c user.name=t -c user.email=t@t commit -q -m rec');
read_man = @(id) jsondecode(fileread(fullfile(repo, 'results', 'runs', id, 'run_manifest.json')));
p = small_test_params();

%% Guards: hypothesis required; uncommitted simulation code refused (nothing recorded)
try, run_snapshot_series('  ', p, repo); error('x:noThrow', 'no throw');
catch e, assert(strcmp(e.identifier, 'run_snapshot_series:hypothesis')); end
mkdir(fullfile(repo, 'src')); fid = fopen(fullfile(repo, 'src', 'x.m'), 'w'); fclose(fid);
try, run_snapshot_series('h', p, repo); error('x:noThrow', 'no throw');
catch e, assert(strcmp(e.identifier, 'run_snapshot_series:dirty')); end
rmdir(fullfile(repo, 'src'), 's');
assert(numel(dir(fullfile(repo, 'results', 'runs'))) == 2);          % only . and ..

%% Completed run with an uncommitted doc change: allowed (records/docs never change a trajectory)
fid = fopen(fullfile(repo, 'docs', 'EXPERIMENT_LOG.md'), 'a'); fprintf(fid, '\n'); fclose(fid);
id = run_snapshot_series('completes', p, repo);
m = read_man(id); d = fullfile(repo, 'results', 'runs', id);
assert(strcmp(m.metrics.status, 'completed') && strcmp(m.hypothesis, 'completes'));
assert(~m.git.dirty && strcmp(m.git.dirty_scope, 'src config experiments'));
assert(exist(fullfile(d, 'snapshots.mat.dvc'), 'file') == 2 && exist(fullfile(d, 'REPORT.md'), 'file') == 2);
assert(exist(fullfile(d, 'figures', 'spatial_snapshots.png'), 'file') == 2);
rows = read_run_log(fullfile(repo, 'results', 'run_log.csv'));
assert(numel(rows) == 1 && strcmp(rows(1).run_id, id));
assert(~isempty(strfind(fileread(fullfile(repo, 'docs', 'NOTEBOOK.md')), id)));
commit_all();

%% Crashed run: error rethrown, crash record complete with partial data
q = p; q.domain.Lx = 0.5; q.domain.Ly = 0.5; q.domain.Nx = 25; q.domain.Ny = 25;
q.vasc.x_parent = [0.05 0.45]; q.abm.R0 = 0.15; q.abm.T_cycle = 1; q.time.t_end = 20;   % mechanics pushes cells out of the domain in the step to t = 3.5 h
q.abm.K_cyc = 0; q.abm.k_apo = 0; q.pde.k_reg = Inf;   % pre-2026-12-02 cell rules: the O2-dependent cycle delays this crash to 4.5 h
pause(1.1);                                                               % distinct second-resolution run_id
try, run_snapshot_series('crashes', q, repo); error('x:noThrow', 'no throw');
catch e, assert(strcmp(e.identifier, 'project_cells_to_grid:outside'), e.message); end
rows = read_run_log(fullfile(repo, 'results', 'run_log.csv'));
assert(numel(rows) == 2);
id = rows(2).run_id; m = read_man(id); d = fullfile(repo, 'results', 'runs', id);
assert(strcmp(m.metrics.status, 'crashed') && m.metrics.crashed_at_h == 3);     % the step to t = 3.5 moved cells out and failed itself
assert(strcmp(m.metrics.error_identifier, 'project_cells_to_grid:outside') && ~isempty(m.metrics.error_message));
assert(isfield(m.metrics, 'D_end_mm') && isfield(m.metrics, 'dRdt_late_um_per_h'));
S = load(fullfile(d, 'crash_state.mat'));
assert(S.results.history(end).t == 3 && isequal([S.results.snapshots.t], [1 2 3]) && S.results.final_state.t == 3);
assert(all(S.results.final_state.cells.pos(:) > 0 & S.results.final_state.cells.pos(:) < 0.5));   % truly last good state
assert(exist(fullfile(d, 'crash_state.mat.dvc'), 'file') == 2);
assert(numel(dir(fullfile(repo, 'results', 'checkpoints', '*.mat'))) == 0);   % a crash deletes its checkpoint too
rep = fileread(fullfile(d, 'REPORT.md'));
assert(~isempty(strfind(rep, '| status | crashed |')) && ~isempty(strfind(rep, 'figures/shape_metrics.png')));
nb = fileread(fullfile(repo, 'docs', 'NOTEBOOK.md'));
assert(~isempty(strfind(nb, id)) && ~isempty(strfind(nb, '| crashed |')));
commit_all();

%% Crash before the first snapshot and the first history save: record still written
q.time.snapshot_interval = 10; q.time.save_interval = 10;
pause(1.1);
try, run_snapshot_series('crashes early', q, repo); error('x:noThrow', 'no throw');
catch e, assert(strcmp(e.identifier, 'project_cells_to_grid:outside')); end
rows = read_run_log(fullfile(repo, 'results', 'run_log.csv'));
m = read_man(rows(3).run_id);
assert(strcmp(m.metrics.status, 'crashed') && ~isfield(m.metrics, 'dRdt_late_um_per_h'));   % one history point: no slope
assert(exist(fullfile(repo, 'results', 'runs', rows(3).run_id, 'figures', 'growth_curves.png'), 'file') == 2);
commit_all();

%% Same rule at record time: simulation code differs from the start commit -> refused, nothing written
g = get_git_provenance(repo); g.commit = repmat('0', 1, 40); g.short_commit = '0000000';
n = numel(read_run_log(fullfile(repo, 'results', 'run_log.csv')));
try, record_run(repo, g, p, struct('hypothesis', 'h', 'runtime_sec', 0, 'metrics', struct('status', 'crashed')), struct(), 'x.mat');
     error('x:noThrow', 'no throw');
catch e, assert(strcmp(e.identifier, 'record_run:moved')); end
assert(numel(read_run_log(fullfile(repo, 'results', 'run_log.csv'))) == n);

%% Baseline wrapper: one end-of-run snapshot, same recording
pause(1.1);
id = run_baseline_demo('baseline', p, repo);
S = load(fullfile(repo, 'results', 'runs', id, 'snapshots.mat'));
assert(numel(S.results.snapshots) == 1 && S.results.snapshots(1).t == p.time.t_end);
assert(strcmp(read_man(id).metrics.status, 'completed'));
rmdir(repo, 's');
