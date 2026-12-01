%% ========================================================================
% FILE:         tests/unit/test_append_run_log.m
% ROLE:         Unit-test every branch and edge case of src/sweeps/append_run_log.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/sweeps/append_run_log.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

m.run_id = 'R1'; m.timestamp_utc = '2026-01-01T00:00:00Z';
m.git = struct('commit', 'abc', 'dirty', false);
m.reproducibility = struct('param_hash_sha256', 'ff', 'rng_seed', 7);
m.runtime_sec = 1.25;
m.metrics = struct('note', 'a,"b"', 'D', 1.5);
m.manifest_path = '/x/run_manifest.json';
f = [tempname(), '.csv'];

%% First call creates header + row; JSON with commas/quotes stays one quoted field
append_run_log(f, m);
L = strsplit(strtrim(fileread(f)), sprintf('\n'));
assert(numel(L) == 2);
assert(strcmp(L{1}, 'run_id,timestamp_utc,git_commit,git_dirty,param_hash,seed,runtime_sec,summary_metrics_json,manifest_path'));
row1 = L{2};
assert(strcmp(row1, '"R1","2026-01-01T00:00:00Z","abc","false","ff","7","1.250","{""note"":""a,\""b\"""",""D"":1.5}","/x/run_manifest.json"'));
fields = regexp(row1, '"((?:[^"]|"")*)"', 'tokens');
assert(numel(fields) == 9);
assert(isequal(jsondecode(regexprep(fields{8}{1}, '""', '"')), m.metrics));   % regexprep: strrep replaces overlapping matches

%% Second call appends without touching the existing rows or repeating the header
m.run_id = 'R2'; m.git.dirty = true;
append_run_log(f, m);
L = strsplit(strtrim(fileread(f)), sprintf('\n'));
assert(numel(L) == 3 && strcmp(L{2}, row1) && strncmp(L{3}, '"R2"', 4));
assert(~isempty(strfind(L{3}, '"true"')));
delete(f);
