function s = run_label(man, id, entries)
%% ========================================================================
% FILE:         analysis/run_label.m
% ROLE:         Give one run a short human label (e.g. 'G') for tables, legends and the browser.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — reporting utility
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   run manifest (metrics.label, hypothesis), src/sweeps/parse_experiment_log.m entries
%   - Downstream Callers:analysis/build_report_pack.m, analysis/build_records_browser.m
%   - Coupled Modules:   docs/EXPERIMENT_LOG.md (entry titles)
%   - Verification Test: tests/unit/test_records_browser.m
%
% INPUTS:       man — decoded run_manifest.json; id — run_id; entries — parsed experiment log
% OUTPUTS:      s — label: metrics.label without 'run_' > 'run X' named in the hypothesis >
%               the single run letter of its log entry title '(run X' > the label written before the run_id
%               in its log entry ('47 `<run_id>`', as sweep entries list their runs) > the run_id
% ASSUMPTIONS:  A log title naming several runs ('runs K = ..., L = ...') is not used for labels.
% ========================================================================
s = id;
if isfield(man.metrics, 'label'), s = strrep(man.metrics.label, 'run_', ''); return; end
if isfield(man, 'hypothesis')
    tok = regexp(man.hypothesis, '\<[Rr]un ([A-Z]|[0-9]+)\>', 'tokens', 'once');
    if ~isempty(tok), s = tok{1}; return; end
end
for e = entries'
    tok = regexp(e.title, '\([Rr]un ([A-Z]|[0-9]+)\>', 'tokens', 'once');
    if any(strcmp(e.run_ids, id)) && ~isempty(tok), s = tok{1}; return; end
end
for e = entries'
    tok = regexp(e.text, ['\<([A-Z]|[0-9]+) `' id '`'], 'tokens', 'once');   % '47 `<run_id>`' in the entry's run list
    if any(strcmp(e.run_ids, id)) && ~isempty(tok), s = tok{1}; return; end
end
end
