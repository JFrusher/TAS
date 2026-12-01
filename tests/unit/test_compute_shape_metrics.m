%% ========================================================================
% FILE:         tests/unit/test_compute_shape_metrics.m
% ROLE:         Unit-test every branch and edge case of src/metrics/compute_shape_metrics.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/metrics/compute_shape_metrics.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

p = small_test_params();
c = ones(p.domain.Ny, p.domain.Nx) * 0.5;
h = sqrt(3) * 0.01;
[iy, ix] = ndgrid(-25:25, -15:15);
xy = [0.02 * ix(:) + 0.01 * mod(iy(:), 2), h * iy(:)];

%% Hex-packed disk: round, no cavity, rim depth = outer prolif band
disk = xy(hypot(xy(:, 1), xy(:, 2)) < 0.3, :);
r = hypot(disk(:, 1), disk(:, 2));
cells.pos = disk + 0.5;
cells.state = uint8(1 + (r < 0.25) + (r < 0.15));       % prolif rim 50 um, hypoxic, necrotic core
m = compute_shape_metrics(cells, c, p);
assert(abs(m.R_edge_mean - 0.29) < 0.01);
assert(m.roughness < 0.03 && m.perimeter_factor < 1.10);     % noise floor of a round hex disk (header)
assert(m.cavity_radius < 0.04);
assert(abs(m.prolif_depth - (m.R_edge_mean - 0.25)) < 0.01);    % rim r in [0.25, 0.3)
assert(abs(m.viable_depth - 0.125) < 0.015);                     % 90th pct of depth for r >= 0.15
assert(abs(m.c_prolif - 0.5) < 1e-12);

%% Ring: cavity radius = inner radius
ring = disk(r > 0.12, :);
cells.pos = ring + 0.5; cells.state = ones(size(ring, 1), 1, 'uint8');
m = compute_shape_metrics(cells, c, p);
assert(abs(m.cavity_radius - 0.125) < 0.01);

%% Two-lobed shape: roughness and perimeter factor rise
lob = xy(hypot(xy(:, 1) - 0.1, xy(:, 2)) < 0.18 | hypot(xy(:, 1) + 0.1, xy(:, 2)) < 0.18, :);
cells.pos = lob + 0.5; cells.state = ones(size(lob, 1), 1, 'uint8');
m = compute_shape_metrics(cells, c, p);
assert(m.roughness > 0.2 && m.perimeter_factor > 1.1);

%% Empty sector (deep cleft) reads as zero edge radius, not an error
cells.pos = 0.5 + [0.2 0; 0 0.2; -0.2 0; 0 -0.2]; cells.state = ones(4, 1, 'uint8');
m = compute_shape_metrics(cells, c, p);
assert(m.R_edge_mean < 0.2 * 4 / 72 + 1e-12 && m.roughness > 3);   % only 4 of 72 sectors hold tissue
