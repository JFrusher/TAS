%% ========================================================================
% FILE:         tests/unit/test_report_pack.m
% ROLE:         Check the cross-run report pack on the real records: every run loads, every asset is written.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — reporting test
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/{build_report_pack, load_run_series, plot_run_comparison, export_figure}.m, results/
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   tests/unit/test_run_records_integrity.m
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'analysis'));

%% Pack written to a temp folder (read-only on results/): figures as PNG + PDF, table, evidence chain
out = tempname();
build_report_pack(root, out);
for f = {'comparison_growth', 'comparison_shape', 'comparison_edge_modes'}
    assert(exist(fullfile(out, 'figures', [f{1} '.png']), 'file') == 2 && exist(fullfile(out, 'figures', [f{1} '.pdf']), 'file') == 2, f{1});
end
rows = read_run_log(fullfile(root, 'results', 'run_log.csv'));
table = fileread(fullfile(out, 'runs_table.csv'));
chain = fileread(fullfile(out, 'EVIDENCE_CHAIN.md'));
for k = 1:numel(rows)
    assert(~isempty(strfind(table, rows(k).run_id)) && ~isempty(strfind(chain, rows(k).run_id)), rows(k).run_id);
end
entries = parse_experiment_log(fileread(fullfile(root, 'docs', 'EXPERIMENT_LOG.md')));
assert(all(arrayfun(@(e) ~isempty(strfind(chain, ['## ' e.title])), entries)));
assert(numel(strsplit(strtrim(table), sprintf('\n'))) == numel(rows) + 1);
rmdir(out, 's');

%% Adapter: a run folder with no data and no log gives an empty series, not an error
d = tempname(); mkdir(d);
s = load_run_series(d);
assert(isempty(s.t) && isempty(s.snapshots) && strcmp(s.source, 'none'));
rmdir(d, 's');
