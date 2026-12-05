%% ========================================================================
% FILE:         tests/unit/test_measure_plateau_balance.m
% ROLE:         Unit-test every branch of analysis/measure_plateau_balance.m on a synthetic run with known answers.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/measure_plateau_balance.m, analysis/compute_oxygen_depths.m, config/default_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(root, 'analysis'), fullfile(root, 'config'));
p = default_params(); p.domain.Nx = 100; p.domain.Ny = 100; p.domain.dx = 0.02; p.domain.dy = 0.02;
ctr = [1, 1]; R = 0.5;
t = 0:12:240;
H = struct('t', num2cell(t), 'R_eff', R, 'n_born', num2cell(10 * t), 'n_died', num2cell(9 * t), ...
           'n_removed', num2cell(8 * t), 'N_prolif', 400, 'N_hyp', 1600);
[X, Y] = meshgrid(((1:100) - 0.5) * 0.02, ((1:100) - 0.5) * 0.02); r = hypot(X - ctr(1), Y - ctr(2));
c = 0.05 + 0.4 * min(max(r - 0.15, 0), 0.35) / 0.35; c(r >= R) = 0.8;    % flat core, linear rim, host outside
[gx, gy] = meshgrid(0.01:0.02:1.99); pos = [gx(:), gy(:)]; rc = hypot(pos(:, 1) - 1, pos(:, 2) - 1);
pos = pos(rc < R, :); rc = rc(rc < R);
cells = struct('pos', pos, 'state', 1 + 2 * (rc < 0.16));                % dead core inside 0.16 mm
snaps = struct('t', num2cell(48:48:240), 'c', c, 'cells', cells);

%% Rates, counts and geometry of the synthetic run
M = measure_plateau_balance(H, snaps, p, [48 240]);
assert(abs(M.births_h - 10) < 1e-9 && abs(M.deaths_h - 9) < 1e-9 && abs(M.lysed_h - 8) < 1e-9);
assert(M.viable == 2000 && M.prolif == 400 && abs(M.b - 0.005) < 1e-12 && abs(M.apo_h - 2000 * p.abm.k_apo) < 1e-12);
assert(M.R_mm == R && M.n_snap == 5);
assert(abs(M.Rn_mm - 0.16) < 0.02 && abs(M.w_mm - (R - M.Rn_mm)) < 1e-12);  % dead/live boundary within one shell
assert(abs(M.beta - M.Rn_mm^2 / (R^2 - M.Rn_mm^2)) < 1e-12);
assert(abs(M.x_hyp_mm - 0.175) < 0.02);                                  % c = c_hyp = 0.25 at r = 0.325 mm
assert(abs(M.c_edge - 0.44) < 0.02);                                     % mean O2 over 0.48-0.50 mm

%% No dead shell: no core (Rn = 0); all dead: no rim (w = 0)
s2 = snaps; for k = 1:numel(s2), s2(k).cells.state(:) = 1; end
M2 = measure_plateau_balance(H, s2, p, [48 240]); assert(M2.w_mm == R);
s3 = snaps; for k = 1:numel(s3), s3(k).cells.state(:) = 3; end
M3 = measure_plateau_balance(H, s3, p, [48 240]); assert(M3.w_mm == 0);

%% Error: a window with too few samples
try, measure_plateau_balance(H, snaps, p, [1000 2000]); error('no error'); catch e, assert(strcmp(e.identifier, 'measure_plateau_balance:window')); end
fprintf('measure_plateau_balance: rates, counts, core radius, O2 depth, edge O2, both edge cases and the error pass\n');
