function m = compute_shape_metrics(cells, c, params)
%% ========================================================================
% FILE:         src/metrics/compute_shape_metrics.m
% ROLE:         Extract tumor shape and internal-structure observables from one spatial snapshot.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Greenspan1976] Greenspan (1976). J Theor Biol 56(1):229-242.
%                DOI: 10.1016/S0022-5193(76)80054-9 | Used for: boundary shape (in)stability observables
%   - [Greenspan1972] Greenspan (1972). Stud Appl Math 51(4):317-340.
%                DOI: 10.1002/sapm1972514317 | Used for: proliferating rim / viable band / necrotic core zoning
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   snapshot cells + O2 field from experiments/run_snapshot_series.m
%   - Downstream Callers:analysis/plot_shape_metrics.m
%   - Coupled Modules:   src/metrics/compute_growth_metrics.m
%   - Verification Test: tests/unit/test_compute_shape_metrics.m
%
% INPUTS:       cells (pos [mm], state); c [Ny x Nx] O2 [-]; params.domain
% OUTPUTS:      m.R_edge_mean [mm], m.roughness = std/mean of edge radius [-],
%               m.perimeter_factor = polygon perimeter / (2 pi R_edge_mean) [-],
%               m.cavity_radius [mm] (1st pct of cell distance to centroid),
%               m.viable_depth, m.prolif_depth [mm] (90th pct depth below the local edge),
%               m.c_prolif [-] mean O2 at proliferating cells
% ASSUMPTIONS:  Edge radius per 5-degree sector = 95th percentile of cell distances from the
%               centroid in that sector; an empty sector (deep cleft) counts as R = 0. Noise floor:
%               a perfectly round hex-packed disk (R ~ 0.3 mm, 20 um cells) gives roughness
%               ~0.02 and perimeter_factor ~1.08 (tests/unit/test_compute_shape_metrics.m).
% ========================================================================
nb = 72;
ctr = mean(cells.pos, 1);
d = cells.pos - ctr;
r = hypot(d(:, 1), d(:, 2));
bin = min(floor((atan2(d(:, 2), d(:, 1)) + pi) / (2 * pi) * nb) + 1, nb);
Re = accumarray(bin, r, [nb, 1], @(x) prctile(x, 95), 0);   % empty sector: no tissue that way, R = 0
a = ((1:nb + 1)' - 0.5) * 2 * pi / nb - pi;
Rc = [Re; Re(1)];
m.R_edge_mean = mean(Re);
m.roughness = std(Re) / mean(Re);
m.perimeter_factor = sum(hypot(diff(Rc .* cos(a)), diff(Rc .* sin(a)))) / (2 * pi * mean(Re));
m.cavity_radius = prctile(r, 1);
depth = Re(bin) - r;
m.viable_depth = prctile(depth(cells.state < 3), 90);
m.prolif_depth = prctile(depth(cells.state == 1), 90);
dom = params.domain;
idx = sub2ind([dom.Ny, dom.Nx], floor(cells.pos(:, 2) / dom.dy) + 1, floor(cells.pos(:, 1) / dom.dx) + 1);
m.c_prolif = mean(c(idx(cells.state == 1)));
end
