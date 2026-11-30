%% ========================================================================
% FILE:         tests/unit/test_apply_lysis_drift.m
% ROLE:         Unit-test every branch and edge case of src/abm/apply_lysis_drift.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/apply_lysis_drift.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

p = small_test_params();
Z = zeros(p.domain.Ny, p.domain.Nx);          % no occupancy -> no voids

%% Nothing lost and no voids: positions unchanged
pos = [0 0; 1 0; -1 0; 0 1; 0 -1] + 2;
lost.pos = zeros(0, 2); lost.area = zeros(0, 1);
assert(isequal(apply_lysis_drift(pos, lost, Z, p), pos));

%% Area lost at the centre: r'^2 = r^2 - A/pi for every outer cell; centre cell stays
lost.pos = [2 2]; lost.area = 0.36 * pi;
q = apply_lysis_drift(pos, lost, Z, p);
assert(norm(q(1, :) - [2 2]) < 1e-12);
assert(max(abs(sqrt(sum((q(2:end, :) - 2).^2, 2)) - sqrt(1 - 0.36))) < 1e-12);

%% Loss outside a cell's radius does not move it; loss bigger than its disk maps it to the centre
pos = [0 0; 0.5 0; -0.5 0; 2 0; -2 0] + 5;
lost.pos = [5 + 1, 5; 5 - 1, 5]; lost.area = [0.5; 0.5];
q = apply_lysis_drift(pos, lost, Z, p);
assert(isequal(q(1:3, :), pos(1:3, :)));
assert(abs(norm(q(4, :) - 5) - sqrt(4 - 1 / pi)) < 1e-12);
lost.pos = [5 5]; lost.area = 20;                % > pi*2^2: would map past the centroid
q = apply_lysis_drift(pos, lost, Z, p);
rq = hypot(q(:, 1) - 5, q(:, 2) - 5);
r0 = hypot(pos(:, 1) - 5, pos(:, 2) - 5);
assert(rq(1) == 0 && all(rq(2:5) <= p.abm.r_cell + 1e-15));    % packed into the central disk
assert(abs(rq(4) - p.abm.r_cell) < 1e-15);                     % outermost degenerate cell at r_cell
assert(isequal(sort(rq(2:5)) == rq(2:5), sort(r0(2:5)) == r0(2:5)) && rq(4) > rq(2));   % radial order kept
assert(size(unique(round(q * 1e12), 'rows'), 1) == 5);          % no coincident centres, even on one ray
assert(all(abs(q(:, 2) - 5) < 1e-12) && q(4, 1) > 5 && q(5, 1) < 5);   % angles kept

%% A cell already within one cell radius of the centroid does not move outward
pos = [5 5; 5 + 0.5 * p.abm.r_cell, 5; 5 - 0.5 * p.abm.r_cell, 5];
q = apply_lysis_drift(pos, struct('pos', [5 5], 'area', 1), Z, p);
assert(isequal(q, pos));

%% Enclosed void is refilled: ring of occupied grid cells with an empty core
[X, Y] = meshgrid(((1:p.domain.Nx) - 0.5) * p.domain.dx);
rr = hypot(X - 0.5, Y - 0.5);
phi = double(rr > 0.1 & rr < 0.3);
[closed, enclosed] = compute_tumor_masks(phi);
Avoid = nnz(enclosed & ~closed) * p.domain.dx^2;
assert(Avoid > 0.9 * pi * 0.1^2);
pos = [0.5 + [0.2; 0.25; -0.2; 0; 0], 0.5 + [0; 0; 0; 0.2; -0.2]];   % centroid ~ (0.51, 0.5)
lost.pos = zeros(0, 2); lost.area = zeros(0, 1);
q = apply_lysis_drift(pos, lost, phi, p);
r0 = hypot(pos(:,1) - mean(pos(:,1)), pos(:,2) - mean(pos(:,2)));
r1 = hypot(q(:,1) - mean(pos(:,1)), q(:,2) - mean(pos(:,2)));
assert(all(r1 < r0));                                          % every cell outside the void moves in
assert(abs(r0(2)^2 - r1(2)^2 - Avoid / pi) < 2 * p.domain.dx^2); % outermost cell: the whole void inside it

