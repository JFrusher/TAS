function export_figure(f, out_png)
%% ========================================================================
% FILE:         analysis/export_figure.m
% ROLE:         Save one figure as a 300-dpi PNG plus a vector PDF next to it, then close it.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — figure export (CLAUDE.md section 5, publication-ready figures)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/plot_*.m (figure handle)
%   - Downstream Callers:analysis/plot_growth_curves.m, plot_spatial_snapshots.m, plot_radial_profiles.m,
%                        plot_shape_metrics.m, plot_run_comparison.m
%   - Coupled Modules:   none
%   - Verification Test: tests/unit/test_run_records_pipeline.m, tests/unit/test_report_pack.m
%
% INPUTS:       f — figure handle; out_png — target path ending in .png
% OUTPUTS:      out_png (300 dpi) and the same name with .pdf (vector)
% ASSUMPTIONS:  Font size 11 pt for every text object; PDF page sized to the figure.
% ========================================================================
set(findall(f, '-property', 'FontSize'), 'FontSize', 11);
set(f, 'PaperPositionMode', 'auto');
pp = get(f, 'PaperPosition');
set(f, 'PaperSize', pp(3:4));
print(f, out_png, '-dpng', '-r300');
print(f, [out_png(1:end - 4) '.pdf'], '-dpdf');
close(f);
end
