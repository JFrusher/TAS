function [theta_deg, elong] = compute_principal_axis(pts)
%% ========================================================================
% FILE:         analysis/compute_principal_axis.m
% ROLE:         Return the major-axis angle and elongation of a 2-D point set from its second central moments.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — pure numerical utility (principal axis of the 2 x 2 point covariance)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   recorded snapshots: cell positions, or pixel centres of the enclosed mask from
%                        src/abm/compute_tumor_masks.m
%   - Downstream Callers:analysis/evidence_cooption_dormancy.m (orientation of the breakup against the parents)
%   - Coupled Modules:   src/metrics/compute_edge_modes.m (l = 2 amplitude of the same shapes, without its phase)
%   - Verification Test: tests/unit/test_compute_principal_axis.m
%
% INPUTS:       pts [N x 2] — x, y positions [mm], N >= 3
% OUTPUTS:      theta_deg — angle of the major axis from +x [deg], in [-90, 90] (an axis, so theta and theta +- 180
%               are the same); elong [-] — (lambda_1 - lambda_2)/(lambda_1 + lambda_2) of the covariance
%               eigenvalues: 0 for an isotropic set, (a^2 - b^2)/(a^2 + b^2) for a filled ellipse, -> 1 for a line
% PARAMETERS & UNITS:
%   - none
% ========================================================================
if size(pts, 1) < 3
    error('compute_principal_axis:points', 'Need at least 3 points, got %d.', size(pts, 1));
end
d = pts - mean(pts, 1);
C = (d' * d) / size(d, 1);                                    % second central moments [mm^2]
theta_deg = 0.5 * atan2d(2 * C(1, 2), C(1, 1) - C(2, 2));      % major axis of C
ev = eig(C);                                                  % ascending
elong = (ev(2) - ev(1)) / (ev(1) + ev(2));
end
