%% ========================================================================
% FILE:         tests/unit/test_read_run_log.m
% ROLE:         Unit-test every branch and edge case of src/sweeps/read_run_log.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/sweeps/read_run_log.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

f = [tempname(), '.csv'];
m.run_id = '20260101T000000Z_0123abcd'; m.timestamp_utc = '2026-01-01T00:00:00Z';
m.git = struct('commit', 'abc', 'dirty', true);
m.reproducibility = struct('param_hash_sha256', 'ff', 'rng_seed', 3);
m.runtime_sec = 2.5; m.metrics = struct('note', 'a,"b"', 'D', 1.5); m.manifest_path = '/x/m.json';

%% Round trip with append_run_log
append_run_log(f, m); m2 = m; m2.run_id = 'R2'; m2.git.dirty = false; append_run_log(f, m2);
r = read_run_log(f);
assert(numel(r) == 2 && strcmp(r(1).run_id, m.run_id) && r(1).git_dirty && ~r(2).git_dirty);
assert(r(1).seed == 3 && r(1).runtime_sec == 2.5 && isequal(r(1).summary_metrics, m.metrics));
assert(strcmp(r(2).manifest_path, '/x/m.json'));

%% Header only: empty result
g = [tempname(), '.csv']; fid = fopen(g, 'w');
fprintf(fid, 'run_id,timestamp_utc,git_commit,git_dirty,param_hash,seed,runtime_sec,summary_metrics_json,manifest_path\n'); fclose(fid);
assert(isempty(read_run_log(g)));

%% Errors: wrong header, malformed row
fid = fopen(g, 'w'); fprintf(fid, 'a,b\n'); fclose(fid);
try, read_run_log(g); error('x:noThrow', 'no throw'); catch e, assert(strcmp(e.identifier, 'read_run_log:header')); end
fid = fopen(f, 'a'); fprintf(fid, '"only","three","fields"\n'); fclose(fid);
try, read_run_log(f); error('x:noThrow', 'no throw'); catch e, assert(strcmp(e.identifier, 'read_run_log:row')); end
delete(f); delete(g);
