function A = compute_open_cavity_area(closed, enclosed, params)
%% ========================================================================
% FILE:         src/metrics/compute_open_cavity_area.m
% ROLE:         Measure the area of cavities open to the exterior: inside the tumour envelope but outside the enclosed mask.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — pure observable extraction (Phase 2 decision 2.0d: track open-cavity hollowing)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/compute_tumor_masks.m (closed, enclosed; also used for the envelope hole fill)
%   - Downstream Callers:src/metrics/compute_growth_metrics.m
%   - Coupled Modules:   none
%   - Verification Test: tests/unit/test_compute_open_cavity_area.m
%
% INPUTS:       closed, enclosed [Ny x Nx] logical masks; params.domain.dx [mm],
%               params.metrics.envelope_radius [mm]
% OUTPUTS:      A [mm^2] area of the envelope not in the enclosed mask
% ASSUMPTIONS:  Envelope = closed footprint after a closing with a disk of radius envelope_radius, then
%               hole-filled. Clefts narrower than ~2 envelope radii count as cavity; wider bays are exterior.
%               Sealed voids are in the enclosed mask, so they are not counted here.
%
% PARAMETERS & UNITS:
%   - envelope_radius: closing radius that defines the tumour envelope [mm]
% ========================================================================
dx = params.domain.dx;
n = round(params.metrics.envelope_radius / dx);
[x, y] = meshgrid(-n:n);
B = double(x.^2 + y.^2 <= n^2);
big = conv2(double(conv2(double(closed), B, 'same') > 0), B, 'same') > nnz(B) - 0.5;   % morphological closing
[~, env] = compute_tumor_masks(double(big), params);                                    % hole fill of the envelope
A = nnz(env & ~enclosed) * dx^2;
end
