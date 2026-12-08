%% ========================================================================
% FILE:         tests/unit/test_records_browser.m
% ROLE:         Check the HTML records browser data (every run, labels, DVC status, series) and the shared run labels.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — reporting test
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/{build_records_browser, run_label, records_browser.html}.m, results/
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   tests/unit/test_run_records_integrity.m
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'analysis'));

%% Browser built into a temp folder: template copied, data.js decodes to one record per logged run
out = tempname();
build_records_browser(root, out);
assert(exist(fullfile(out, 'index.html'), 'file') == 2);
assert(strcmp(fileread(fullfile(out, 'index.html')), fileread(fullfile(root, 'analysis', 'records_browser.html'))));
js = fileread(fullfile(out, 'data.js'));
i = strfind(js, 'window.RUNS = ');
R = jsondecode(strtrim(regexprep(js(i + 14:end), ';\s*$', '')));
if isstruct(R), R = num2cell(R); end
rows = read_run_log(fullfile(root, 'results', 'run_log.csv'));
ids = cellfun(@(r) r.run_id, R, 'UniformOutput', false);
assert(numel(R) == numel(rows) && isequal(sort(ids(:)), sort({rows.run_id}')));
for k = 1:numel(R)
    r = R{k};
    assert(~isempty(r.label) && isfield(r, 'files') && isfield(r, 'series') && isfield(r.manifest, 'git'), r.run_id);
    rd = fullfile(root, 'results', 'runs', r.run_id);
    mats = dir(fullfile(rd, '*.mat'));
    f = r.files; if iscell(f), f = [f{:}]; end
    for m = mats'
        e = f(strcmp({f.name}, m.name));
        assert(numel(e) == 1 && e.dvc_tracked && numel(e.md5) == 32 && strncmp(e.pull, 'dvc pull results/runs/', 22), [r.run_id ' ' m.name]);
    end
end
rmdir(out, 's');

%% Shared labels: manifest label > 'run X' in the hypothesis > single-run title letter > run_id
e = struct('title', {'Grid test (runs K = a, L = b)', 'Thing (run Q)', 'Sweep: runs 52-53'}, 'text', {'', '', '- 52 `id6` (seed 1), 53 `id7`'}, ...
           'run_ids', {{'id1', 'id2'}, {'id3'}, {'id6', 'id7'}})';
assert(strcmp(run_label(struct('metrics', struct('label', 'run_B')), 'x', e), 'B'));
assert(strcmp(run_label(struct('metrics', struct(), 'hypothesis', 'Grid refinement run L (dx = 0.01)'), 'id2', e), 'L'));
assert(strcmp(run_label(struct('metrics', struct()), 'id1', e), 'id1'));          % multi-run title not used
assert(strcmp(run_label(struct('metrics', struct(), 'hypothesis', 'Run 27 (seed 3, gamma 3e-4).'), 'id4', e), '27'));          % numeric labels after Z
assert(strcmp(run_label(struct('metrics', struct(), 'hypothesis', 'Run W (grid)'), 'id5', e), 'W'));
assert(strcmp(run_label(struct('metrics', struct()), 'id3', e), 'Q'));
assert(strcmp(run_label(struct('metrics', struct(), 'hypothesis', 'Sweep (runs 52-53)'), 'id7', e), '53'));   % label from the entry's run list
