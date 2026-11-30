%% ========================================================================
% FILE:         tests/unit/test_compute_edge_modes.m
% ROLE:         Unit-test every branch and edge case of src/metrics/compute_edge_modes.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/metrics/compute_edge_modes.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

%% Dense polar cloud with edge R(theta) = 0.4 (1 + 0.1 cos(5 theta)): mode 5 recovered
th = linspace(-pi, pi, 7201)'; th(end) = [];
f = (0:0.025:1)';
[TH, FF] = ndgrid(th, f);
R = 0.4 * (1 + 0.1 * cos(5 * TH));
cells.pos = 3 + [FF(:) .* R(:) .* cos(TH(:)), FF(:) .* R(:) .* sin(TH(:))];
[A, l, Rm] = compute_edge_modes(cells, 12);
assert(l == 5 && abs(A(5) - 0.1) < 0.015 && abs(Rm - 0.38) < 0.02);    % 95th pct sits just inside the edge
assert(all(A([2 3 4 6 7 8]) < 0.01) && numel(A) == 12);

%% Round disk: no dominant mode above the noise floor
R = 0.4 * ones(size(TH));
cells.pos = 3 + [FF(:) .* R(:) .* cos(TH(:)), FF(:) .* R(:) .* sin(TH(:))];
A = compute_edge_modes(cells, 12);
assert(max(A(2:end)) < 0.005);
