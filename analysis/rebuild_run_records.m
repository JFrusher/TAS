function rebuild_run_records(root)
%% ========================================================================
% FILE:         analysis/rebuild_run_records.m
% ROLE:         Regenerate every run report and the notebook index from results/ (idempotent).
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — reporting
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   results/run_log.csv, results/runs/*, config/default_params.m
%   - Downstream Callers:developer (after editing report code or the experiment log)
%   - Coupled Modules:   analysis/write_run_report.m, analysis/build_notebook_index.m, analysis/build_report_pack.m,
%                        analysis/build_records_browser.m, analysis/build_decision_evidence.m (docs/report/decisions/)
%   - Verification Test: tests/unit/test_run_records_integrity.m
%
% INPUTS:       root — repository root
% OUTPUTS:      results/runs/*/REPORT.md (+ figures/ where standard data exist), docs/NOTEBOOK.md, docs/report/*,
%               docs/browser/{index.html, data.js}
% ASSUMPTIONS:  Plot parameters come from each run's own manifest (params as recorded).
% ========================================================================
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'analysis'));
rows = read_run_log(fullfile(root, 'results', 'run_log.csv'));
for k = 1:numel(rows)
    d = fullfile(root, 'results', 'runs', rows(k).run_id);
    man = jsondecode(fileread(fullfile(d, 'run_manifest.json')));
    write_run_report(d, man.reproducibility.params);
    fprintf('report %s\n', rows(k).run_id);
end
build_notebook_index(root);
build_report_pack(root);
build_records_browser(root);
build_decision_evidence(root);
end
