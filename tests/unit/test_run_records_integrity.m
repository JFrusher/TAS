%% ========================================================================
% FILE:         tests/unit/test_run_records_integrity.m
% ROLE:         Fail the suite if any logged run lacks a complete, consistent record.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — record-keeping gate (CLAUDE.md section 5, docs/RUN_RECORDS.md)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   results/run_log.csv, results/runs/*, docs/EXPERIMENT_LOG.md, docs/NOTEBOOK.md,
%                        src/sweeps/read_run_log.m, src/sweeps/parse_experiment_log.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   experiments/*.m, analysis/rebuild_run_records.m
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')));
rows = read_run_log(fullfile(root, 'results', 'run_log.csv'));
ids = {rows.run_id};
entries = parse_experiment_log(fileread(fullfile(root, 'docs', 'EXPERIMENT_LOG.md')));
notebook = fileread(fullfile(root, 'docs', 'NOTEBOOK.md'));

%% Every logged run has a folder with a matching manifest; no orphan folders
d = dir(fullfile(root, 'results', 'runs'));
folders = {d([d.isdir] & ~startsWith({d.name}, '.')).name};
assert(isequal(sort(folders), sort(ids)), 'Run folders and run_log.csv rows differ.');
status = cell(size(ids));
for k = 1:numel(rows)
    man = jsondecode(fileread(fullfile(root, 'results', 'runs', ids{k}, 'run_manifest.json')));
    assert(strcmp(man.run_id, ids{k}) && strcmp(man.git.commit, rows(k).git_commit) && ...
           strcmp(man.reproducibility.param_hash_sha256, rows(k).param_hash), sprintf('Manifest/log mismatch for %s.', ids{k}));
    status{k} = '';
    if isfield(man.metrics, 'status'), status{k} = man.metrics.status; end
end

%% Every run from run J on records its status (completed | crashed); older runs predate the field
STATUS_FROM = '20261130T123220Z_92068ce4';   % run J, first run registered under this rule
for k = 1:numel(ids)
    if ~issorted({STATUS_FROM, ids{k}}), continue; end   % run_id sorts by UTC time
    assert(any(strcmp(status{k}, {'completed', 'crashed'})), sprintf('%s has no valid metrics.status.', ids{k}));
end

%% Every run has a REPORT.md whose figure links all resolve
for k = 1:numel(ids)
    rd = fullfile(root, 'results', 'runs', ids{k});
    rep = fullfile(rd, 'REPORT.md');
    assert(exist(rep, 'file') == 2, sprintf('No REPORT.md for %s.', ids{k}));
    txt = fileread(rep);
    assert(~isempty(strfind(txt, ids{k})), sprintf('REPORT.md of %s does not name its run.', ids{k}));
    links = regexp(txt, '!\[[^\]]*\]\(([^)]+)\)', 'tokens');
    for n = 1:numel(links)
        assert(exist(fullfile(rd, links{n}{1}), 'file') == 2, sprintf('%s: missing figure %s.', ids{k}, links{n}{1}));
    end
end

%% Every data file under results/runs is under DVC control
mats = dir(fullfile(root, 'results', 'runs', '**', '*.mat'));
for k = 1:numel(mats)
    f = fullfile(mats(k).folder, mats(k).name);
    assert(exist([f '.dvc'], 'file') == 2, sprintf('Not DVC-tracked: %s', f));
end

%% Every run has a complete EXPERIMENT_LOG entry (author + non-pending takeaway)
for k = 1:numel(ids)
    hit = arrayfun(@(e) any(strcmp(e.run_ids, ids{k})) && e.complete, entries);
    assert(any(hit), sprintf('No complete EXPERIMENT_LOG entry for %s.', ids{k}));
    if strcmp(status{k}, 'crashed')                      % a crashed run's takeaway must diagnose the crash
        assert(any(arrayfun(@(e) any(strcmp(e.run_ids, ids{k})) && ~isempty(regexpi(e.takeaway, 'crash', 'once')), entries)), ...
               sprintf('Crashed run %s: takeaway does not give the crash diagnosis.', ids{k}));
    end
end

%% NOTEBOOK.md is current: lists every run and no run is marked MISSING
for k = 1:numel(ids)
    assert(~isempty(strfind(notebook, ids{k})), sprintf('NOTEBOOK.md misses %s (run analysis/rebuild_run_records.m).', ids{k}));
end
assert(isempty(strfind(notebook, 'MISSING')), 'NOTEBOOK.md lists a run without a complete log entry.');

%% Report pack is current: runs table and evidence chain cover every run
table = fileread(fullfile(root, 'docs', 'report', 'runs_table.csv'));
chain = fileread(fullfile(root, 'docs', 'report', 'EVIDENCE_CHAIN.md'));
for k = 1:numel(ids)
    assert(~isempty(strfind(table, ids{k})) && ~isempty(strfind(chain, ids{k})), ...
           sprintf('docs/report misses %s (run analysis/rebuild_run_records.m).', ids{k}));
end

%% Records browser is current: data.js lists every run
browser = fileread(fullfile(root, 'docs', 'browser', 'data.js'));
for k = 1:numel(ids)
    assert(~isempty(strfind(browser, ['"run_id":"' ids{k} '"'])), sprintf('docs/browser misses %s (run analysis/rebuild_run_records.m).', ids{k}));
end
