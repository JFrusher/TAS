%% ========================================================================
% FILE:         tests/unit/test_apply_tissue_flow.m
% ROLE:         Unit-test every branch and edge case of src/abm/apply_tissue_flow.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/apply_tissue_flow.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

p = small_test_params();
dx = p.domain.dx;
[X, Y] = meshgrid(((1:p.domain.Nx) - 0.5) * dx);
r = hypot(X - 0.51, Y - 0.51);
disk = double(r < 0.3);                                  % solid tumor footprint, no voids
none.pos = zeros(0, 2); none.area = zeros(0, 1);

%% No lysis and no voids: positions unchanged
pos = [0.4 0.5; 0.6 0.55];
assert(isequal(apply_tissue_flow(pos, none, disk, p), pos));

%% Point sink at the centre: inward flow with |u| = A / (2 pi r), independent of shape
A = 2e-4;
lost.pos = [0.51 0.51]; lost.area = A;
th = (0:7)' * pi / 4;
rr = 0.15;
pos = 0.51 + rr * [cos(th), sin(th)];
q = apply_tissue_flow(pos, lost, disk, p);
d = q - pos;
ur = sum(d .* (pos - 0.51), 2) / rr;                     % radial component (negative = inward)
assert(all(ur < 0));
assert(max(abs(-ur - A / (2 * pi * rr))) < 0.15 * A / (2 * pi * rr));
assert(max(abs(sum(d .* [-sin(th), cos(th)], 2))) < 0.1 * max(abs(ur)));   % nearly radial

%% Enclosed void is refilled: ring footprint, cells on the ring move inward
ring = double(r > 0.1 & r < 0.3);
pos = 0.51 + 0.2 * [cos(th), sin(th)];
q = apply_tissue_flow(pos, none, ring, p);
assert(all(hypot(q(:, 1) - 0.51, q(:, 2) - 0.51) < 0.2));

%% Non-circular tumor (two lobes): flow is toward the local sink, not a global centroid
lobes = double(hypot(X - 0.3, Y - 0.5) < 0.15 | hypot(X - 0.7, Y - 0.5) < 0.15 | (abs(Y - 0.5) < 0.05 & X > 0.3 & X < 0.7));
lost.pos = [0.3 0.5]; lost.area = A;
q = apply_tissue_flow([0.3 0.62; 0.7 0.62], lost, lobes, p);
assert(q(1, 2) < 0.62);                                  % in the lossy lobe: pulled toward its sink
assert(abs(q(2, 2) - 0.62) < 0.1 * abs(q(1, 2) - 0.62)); % far lobe: barely moves
