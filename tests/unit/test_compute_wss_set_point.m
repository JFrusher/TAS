%% ========================================================================
% FILE:         tests/unit/test_compute_wss_set_point.m
% ROLE:         Unit test: Pries' WSS set point against hand-computed values, monotonic rise, and the P <= 10 mmHg error.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Pries2001] tau_e(P) = 100 - 86 exp{-5000 [log(log P)]^5.4}; [Owen2009] Eq. (22)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/compute_wss_set_point.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')));
% Hand values (log10, P in mmHg): P = 100: log10(log10 100) = log10 2 = 0.30103, ^5.4 = 1.530e-3, x5000 = 7.65,
% exp(-7.65) = 4.76e-4, tau = 100 - 0.041 = 99.959. P = 25 (inlet): log10(1.39794) = 0.145489, ln of that -1.92766, x5.4 = -10.4094,
% exp = 3.0149e-5, x5000 = 0.150746, exp(-0.150746) = 0.860065, tau = 100 - 73.966 = 26.034.
t = compute_wss_set_point([100; 25]);
assert(abs(t(1) - 99.959) < 2e-3 && abs(t(2) - 26.034) < 2e-3);
P = linspace(10.5, 200, 400); tp = compute_wss_set_point(P);
assert(isequal(size(tp), size(P)) && all(diff(tp) > 0) && tp(1) > 14 && tp(end) < 100);   % sigmoid from 14 to 100 dyn/cm^2
for bad = {10, 5, NaN, [20 9]}
    try, compute_wss_set_point(bad{1}); error('no error'); catch e, assert(strcmp(e.identifier, 'compute_wss_set_point:range')); end
end
