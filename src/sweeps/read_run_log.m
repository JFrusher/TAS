function rows = read_run_log(log_path)
%% ========================================================================
% FILE:         src/sweeps/read_run_log.m
% ROLE:         Parse the CSV run logbook into a struct array, one element per run.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — provenance utility (RFC 4180 CSV, inverse of append_run_log)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   results/run_log.csv written by src/sweeps/append_run_log.m
%   - Downstream Callers:analysis/build_notebook_index.m, tests/unit/test_run_records_integrity.m
%   - Coupled Modules:   src/sweeps/append_run_log.m
%   - Verification Test: tests/unit/test_read_run_log.m
%
% INPUTS:       log_path — CSV with the append_run_log header
% OUTPUTS:      rows [K x 1] struct: run_id, timestamp_utc, git_commit, git_dirty (logical),
%               param_hash, seed (double), runtime_sec (double), summary_metrics (struct),
%               manifest_path
% ASSUMPTIONS:  Every field is double-quoted with inner quotes doubled; a malformed line or
%               header is an error.
% ========================================================================
cols = {'run_id', 'timestamp_utc', 'git_commit', 'git_dirty', 'param_hash', 'seed', ...
        'runtime_sec', 'summary_metrics_json', 'manifest_path'};
L = strsplit(strtrim(fileread(log_path)), sprintf('\n'));
if ~strcmp(strtrim(L{1}), strjoin(cols, ','))
    error('read_run_log:header', 'Unexpected run log header in %s.', log_path);
end
rows = struct('run_id', {}, 'timestamp_utc', {}, 'git_commit', {}, 'git_dirty', {}, 'param_hash', {}, ...
              'seed', {}, 'runtime_sec', {}, 'summary_metrics', {}, 'manifest_path', {});
for k = 2:numel(L)
    tok = regexp(strtrim(L{k}), '"((?:[^"]|"")*)"', 'tokens');
    if numel(tok) ~= numel(cols)
        error('read_run_log:row', 'Line %d of %s has %d fields, expected %d.', k, log_path, numel(tok), numel(cols));
    end
    v = cellfun(@(t) regexprep(t{1}, '""', '"'), tok, 'UniformOutput', false);   % regexprep: no overlapping matches
    rows(end + 1, 1) = struct('run_id', v{1}, 'timestamp_utc', v{2}, 'git_commit', v{3}, ...
        'git_dirty', strcmp(v{4}, 'true'), 'param_hash', v{5}, 'seed', str2double(v{6}), ...
        'runtime_sec', str2double(v{7}), 'summary_metrics', jsondecode(v{8}), 'manifest_path', v{9}); %#ok<AGROW>
end
end
