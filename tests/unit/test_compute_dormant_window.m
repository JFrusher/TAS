%% ========================================================================
% FILE:         tests/unit/test_compute_dormant_window.m
% ROLE:         Unit-test every branch and edge case of src/metrics/compute_dormant_window.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/metrics/compute_dormant_window.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

g = struct('D_band_mm', [1 2], 'dRdt_max_um_per_h', 0.2, 'min_dormant_h', 200, 'slope_halfwidth_h', 24);
t = (0:12:1200)';

%% Growth, 300 h plateau at 1.2 mm, then growth again: window found, passes
D = min(0.3 + 0.004 * t, 1.2) + max(0, t - 700) * 0.003;   % plateau 225 h .. 700 h
w = compute_dormant_window(t, D, g);
assert(w.passes && w.duration_h >= 400 && w.t_start_h >= 225 && w.t_end_h <= 700 && abs(w.D_mean_mm - 1.2) < 0.01);

%% Plateau below the band (0.8 mm): no window, fails
w = compute_dormant_window(t, min(0.3 + 0.004 * t, 0.8), g);
assert(~w.passes && w.duration_h == 0 && isnan(w.t_start_h));

%% Slow steady growth in band above the rate limit: fails
w = compute_dormant_window(t, 1.0 + 0.001 * t, g);       % dR/dt = 0.5 um/h
assert(~w.passes && w.duration_h == 0);

%% Short dormant spell (< 200 h): found but does not pass; single in-band sample counts as 0 h
D = 0.6 + 0.006 * t; D(t >= 120 & t <= 240) = 1.5;
w = compute_dormant_window(t, D, g);
assert(~w.passes && w.duration_h > 0 && w.duration_h < 200);
w = compute_dormant_window([0; 12; 24], [1.5; 1.5; 1.5], g);
assert(w.duration_h == 24 && ~w.passes);
