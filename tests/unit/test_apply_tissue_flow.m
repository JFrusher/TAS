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
p.pde.gamma_tension = 0;                                  % free-boundary cases; gamma > 0 cases set their own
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
q = apply_tissue_flow(pos, lost, 0.5 * disk, p);          % phi_before = 0.5 + A/dx^2 = 1: the lysed disc was uncovered space
d = q - pos;
ur = sum(d .* (pos - 0.51), 2) / rr;                     % radial component (negative = inward)
assert(all(ur < 0));
assert(max(abs(-ur - A / (2 * pi * rr))) < 0.15 * A / (2 * pi * rr));
assert(max(abs(sum(d .* [-sin(th), cos(th)], 2))) < 0.1 * max(abs(ur)));   % nearly radial

%% Overlapped lysis frees only its share of the covered pixel: phi_before = 3 gives a third of the flow
u1 = q - pos;
u3 = apply_tissue_flow(pos, lost, (3 - A / dx^2) * disk, p) - pos;   % same lysis inside a pixel covered three times
assert(max(abs(u3(:) - u1(:) / 3)) < 1e-12 + 1e-9 * max(abs(u1(:))));

%% Enclosed void is refilled: ring footprint, cells on the ring move inward
ring = double(r > 0.1 & r < 0.3);                        % enclosed void: rate-limited sink, closes over tau_void (run 28, D6)
pos = 0.51 + 0.2 * [cos(th), sin(th)];
step = @(tau) mean(0.2 - hypot(subsref(apply_tissue_flow(pos, none, ring, setfield(p, 'abm', setfield(p.abm, 'tau_void', tau))), substruct('()', {':', 1})) - 0.51, ...
                              subsref(apply_tissue_flow(pos, none, ring, setfield(p, 'abm', setfield(p.abm, 'tau_void', tau))), substruct('()', {':', 2})) - 0.51));
s1 = step(10 * p.time.dt_bio); s2 = step(20 * p.time.dt_bio); s0 = step(p.time.dt_bio);
assert(s1 > 0 && abs(s1 / s2 - 2) < 1e-6);               % inward, and linear in dt/tau_void
assert(abs(s0 / s1 - 10) < 1e-3 && abs(step(0.1 * p.time.dt_bio) / s0 - 1) < 1e-12);   % tau <= dt: the full void in one step (1e-3: radial distance is linear in the step only to first order)

%% Non-circular tumor (two lobes): flow is toward the local sink, not a global centroid
lobes = double(hypot(X - 0.3, Y - 0.5) < 0.15 | hypot(X - 0.7, Y - 0.5) < 0.15 | (abs(Y - 0.5) < 0.05 & X > 0.3 & X < 0.7));
lost.pos = [0.3 0.5]; lost.area = A;
q = apply_tissue_flow([0.3 0.62; 0.7 0.62], lost, 0.5 * lobes, p);
assert(q(1, 2) < 0.62);                                  % in the lossy lobe: pulled toward its sink
assert(abs(q(2, 2) - 0.62) < 0.1 * abs(q(1, 2) - 0.62)); % far lobe: barely moves

%% Surface tension (gamma > 0), no sinks: bumps (mode 3) retreat, a round tumor barely flows
q = p; q.domain.dx = 0.01; q.domain.dy = 0.01; q.domain.Nx = 100; q.domain.Ny = 100;
q.pde.gamma_tension = 3e-5; q.pde.curv_smooth = 0.03;     % R = 30 cells, sigma = 3 cells (finer than the lattice
[Xf, Yf] = meshgrid(((1:100) - 0.5) * 0.01);              % so a pixelated disk adds little mode-4 curvature)
rf = hypot(Xf - 0.51, Yf - 0.51); thf = atan2(Yf - 0.51, Xf - 0.51);
bumpy = double(rf < 0.3 + 0.03 * cos(3 * thf));
ang = (0:71)' * 2 * pi / 72;
pts = 0.51 + 0.27 * [cos(ang), sin(ang)];                 % ring inside the tumor
mode3 = @(o) 2 * mean(sum((o - pts) .* [cos(ang), sin(ang)], 2) .* cos(3 * ang));   % cos(3 theta) part of radial step
a_b = mode3(apply_tissue_flow(pts, none, bumpy, q));
a_r = mode3(apply_tissue_flow(pts, none, double(rf < 0.3), q));
assert(a_b < 0);                                          % bumps retreat (inward under them)
assert(abs(a_r) < 0.05 * abs(a_b));                       % round: no mode-3 flow (lattice adds only mode 4, 8, ...)

%% Lysis on a pixel open to the exterior (cleft reaching the core): no error, no interior flow
cleft = disk; cleft(abs(Y - 0.51) < 0.03 & X > 0.51) = 0;   % slot from the edge to the centre
lost.pos = [0.6 0.51]; lost.area = 2e-4;                    % inside the slot = exterior
pos = [0.4 0.4; 0.45 0.6];
assert(isequal(apply_tissue_flow(pos, lost, cleft, p), pos));

%% Error: surface tension above the explicit-step (no-overshoot) bound
q = p; q.pde.curv_smooth = 0.06; q.pde.gamma_tension = 1.01 * 0.06^3 * exp(1.5) / (3^1.5 * q.time.dt_bio);
try, apply_tissue_flow([0.5 0.5], none, disk, q); error('x:noThrow', 'no throw');
catch e, assert(strcmp(e.identifier, 'apply_tissue_flow:tensionUnstable')); end


%% Shed cell (island off the main body) gets no flow; main-body cells still move (run Q crash)
q = p; q.pde.gamma_tension = 3e-5; q.pde.curv_smooth = 0.06;
island = disk; island(abs(X - 0.92) < 0.01 & abs(Y - 0.51) < 0.01) = 1;   % one lone pixel near the edge
pos = [0.92 0.51; 0.51 0.75];
out = apply_tissue_flow(pos, none, island, q);
assert(isequal(out(1, :), pos(1, :)));
assert(all(isfinite(out(:))) && ~isequal(out(2, :), pos(2, :)));
