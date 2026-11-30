%% ========================================================================
% FILE:         tests/unit/test_parse_experiment_log.m
% ROLE:         Unit-test every branch and edge case of src/sweeps/parse_experiment_log.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/sweeps/parse_experiment_log.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

md = sprintf(['# Log\n\n## Template\n\n### not an entry 20990101T000000Z_00000000\n\n## Entries\n\n', ...
  '### Run X\n- **run_id / git_commit:** `20260101T000000Z_0123abcd`, `20260101T000001Z_0123abcd` / abc\n', ...
  '- **Author:** Claude (draft), 2026-01-01\n- **Takeaway:** supported.\n\n', ...
  '### Run Y\n- **run_id:** `20260102T000000Z_0123abcd`\n- **Author:** Claude\n- **Takeaway:** pending.\n\n', ...
  '### Run Z\n- **run_id:** `20260103T000000Z_0123abcd`\n- **Takeaway:** done.\n']);

%% Entries, run_ids, completeness
e = parse_experiment_log(md);
assert(numel(e) == 3 && strcmp(e(1).title, 'Run X'));
assert(strncmp(e(1).text, '- **run_id / git_commit:**', 26) && ~isempty(strfind(e(1).text, 'supported.')));
assert(isequal(sort(e(1).run_ids), {'20260101T000000Z_0123abcd', '20260101T000001Z_0123abcd'}));
assert(e(1).complete && strcmp(e(1).takeaway, 'supported.') && strcmp(e(1).author, 'Claude (draft), 2026-01-01'));
assert(~e(2).complete);                                   % takeaway pending
assert(~e(3).complete && isempty(e(3).author));           % no author line
assert(~any(strcmp([e.run_ids], '20990101T000000Z_00000000')));   % template section ignored

%% Error: no Entries section
try, parse_experiment_log('# Log'); error('x:noThrow', 'no throw');
catch err, assert(strcmp(err.identifier, 'parse_experiment_log:noEntries')); end
