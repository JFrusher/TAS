function entries = parse_experiment_log(log_md)
%% ========================================================================
% FILE:         src/sweeps/parse_experiment_log.m
% ROLE:         Split docs/EXPERIMENT_LOG.md into entries with their run_ids, author line and takeaway.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — provenance utility
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   docs/EXPERIMENT_LOG.md
%   - Downstream Callers:analysis/build_notebook_index.m, analysis/build_report_pack.m, tests/unit/test_run_records_integrity.m
%   - Coupled Modules:   docs/RUN_RECORDS.md (entry format)
%   - Verification Test: tests/unit/test_parse_experiment_log.m
%
% INPUTS:       log_md — text of the experiment log
% OUTPUTS:      entries [K x 1] struct: title, text (entry body), run_ids (cellstr), author (char, '' if absent),
%               takeaway (char, '' if absent), complete (author present and takeaway not
%               empty / 'pending')
% ASSUMPTIONS:  Entries start with '### ' (only under '## Entries'); run_ids match
%               yyyymmddTHHMMSSZ_<8 hex>; fields are '- **Author:**' and '- **Takeaway:**' lines.
% ========================================================================
i = strfind(log_md, '## Entries');
if isempty(i)
    error('parse_experiment_log:noEntries', 'No "## Entries" section.');
end
parts = regexp(log_md(i(1):end), '\n### ', 'split');
entries = struct('title', {}, 'text', {}, 'run_ids', {}, 'author', {}, 'takeaway', {}, 'complete', {});
for k = 2:numel(parts)
    s = parts{k};
    [title, body] = strtok(s, sprintf('\n'));
    title = strtrim(title);
    ids = unique(regexp(s, '\d{8}T\d{6}Z_[0-9a-f]{8}', 'match'));
    au = regexp(s, '- \*\*Author:\*\*\s*([^\n]*)', 'tokens', 'once');
    ta = regexp(s, '- \*\*Takeaway:\*\*\s*([^\n]*)', 'tokens', 'once');
    au = field_text(au); ta = field_text(ta);
    complete = ~isempty(au) && ~isempty(ta) && isempty(regexpi(ta, '^pending', 'once'));
    entries(end + 1, 1) = struct('title', title, 'text', strtrim(body), 'run_ids', {ids}, 'author', au, 'takeaway', ta, 'complete', complete); %#ok<AGROW>
end
end

function t = field_text(tok)
t = '';
if ~isempty(tok)
    t = strtrim(tok{1});
end
end
