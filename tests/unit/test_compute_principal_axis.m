%% ========================================================================
% FILE:         tests/unit/test_compute_principal_axis.m
% ROLE:         Unit-test every branch of analysis/compute_principal_axis.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (filled ellipse: covariance eigenvalues a^2/4 and b^2/4)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/compute_principal_axis.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(root, 'analysis'));
[u, v] = meshgrid(-3:0.01:3);
axis_gap = @(a, b) abs(mod(a - b + 90, 180) - 90);            % angle between two axes [deg]

%% Filled ellipse a = 2, b = 1 at several angles: axis to 0.5 deg, elongation (4 - 1)/(4 + 1) = 0.6
in = (u / 2).^2 + v.^2 <= 1;
for th = [0 30 -60 90]
    R = [cosd(th) -sind(th); sind(th) cosd(th)];
    p = (R * [u(in) v(in)]')' + [4 4];                        % shifted off the origin: centring is tested too
    [t, e] = compute_principal_axis(p);
    assert(axis_gap(t, th) < 0.5, 'axis %g deg for an ellipse at %g deg', t, th);
    assert(t >= -90 && t <= 90 && abs(e - 0.6) < 0.01, 'theta %g, elongation %g', t, e);
end

%% Filled disc: no elongation
in = u.^2 + v.^2 <= 1;
[~, e] = compute_principal_axis([u(in) v(in)]);
assert(e < 0.01, 'disc elongation %g', e);

%% Error: fewer than 3 points
try, compute_principal_axis([0 0; 1 1]); error('no error'); catch err, assert(strcmp(err.identifier, 'compute_principal_axis:points')); end
fprintf('compute_principal_axis: ellipse axes, disc and the error pass\n');
