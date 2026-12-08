function [A, l_dom, R_mean] = compute_edge_modes(cells, n_modes)
%% ========================================================================
% FILE:         src/metrics/compute_edge_modes.m
% ROLE:         Decompose the tumor edge radius into angular Fourier modes and report the dominant one.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Greenspan1976] Greenspan (1976). J Theor Biol 56(1):229-242.
%                DOI: 10.1016/S0022-5193(76)80054-9 | Used for: boundary perturbation r = R + delta cos(l theta)
%                as the observable of shape (in)stability
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   snapshot cells (pos [mm]) from experiments/run_snapshot_series.m
%   - Downstream Callers:analysis/plot_edge_modes.m (via analysis/build_report_pack.m), analysis/summarize_run.m,
%                        src/metrics/compute_growth_metrics.m (history.edge_modes)
%   - Coupled Modules:   src/metrics/compute_shape_metrics.m (same 72-sector edge radius),
%                        analysis/compute_principal_axis.m (axis of the l = 2 shape)
%   - Verification Test: tests/unit/test_compute_edge_modes.m
%
% INPUTS:       cells.pos [N x 2] mm; n_modes — highest mode returned (<= 35)
% OUTPUTS:      A [n_modes x 1] amplitude of mode l = 1..n_modes relative to the mean edge radius [-];
%               l_dom — mode l >= 2 with the largest amplitude; R_mean — mean edge radius [mm]
% ASSUMPTIONS:  Edge radius per 5-degree sector = 95th percentile of cell distance to the centroid
%               (empty sector = 0, as compute_shape_metrics). l = 1 is a translation, excluded from l_dom.
% ========================================================================
nb = 72;
d = cells.pos - mean(cells.pos, 1);
r = hypot(d(:, 1), d(:, 2));
bin = min(floor((atan2(d(:, 2), d(:, 1)) + pi) / (2 * pi) * nb) + 1, nb);
Re = accumarray(bin, r, [nb, 1], @(x) prctile(x, 95), 0);
F = fft(Re) / nb;
R_mean = real(F(1));
A = 2 * abs(F(2:n_modes + 1)) / R_mean;
[~, i] = max(A(2:end));
l_dom = i + 1;
end
