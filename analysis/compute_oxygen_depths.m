function d = compute_oxygen_depths(c, dx, ctr, R_eff, thresholds)
%% ========================================================================
% FILE:         analysis/compute_oxygen_depths.m
% ROLE:         Depth below the tumour edge at which the radially averaged oxygen first falls below each threshold.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Grimes2014] Grimes, D. R., Kelly, C., Bloch, K., Partridge, M. (2014). "A method for estimating the
%                oxygen consumption rate in multicellular tumour spheroids." J. R. Soc. Interface 11, 20131124.
%                DOI: 10.1098/rsif.2013.1124 | Used for: the diffusion limit (232 +- 22 um) it is compared with
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   results/runs/<id>/snapshots.mat (snapshots(k).c, cells.pos, history R_eff)
%   - Downstream Callers:analysis/build_review_evidence.m
%   - Coupled Modules:   src/pde/step_oxygen_pde.m (the field)
%   - Verification Test: tests/unit/test_review_evidence.m
%
% INPUTS:       c [Ny x Nx] normalised O2; dx [mm]; ctr [1 x 2] tumour centre [mm]; R_eff [mm];
%               thresholds [1 x M] normalised O2
% OUTPUTS:      d [1 x M] depths [mm] (NaN if oxygen never falls below the threshold inside R_eff)
% ASSUMPTIONS:  Annuli 0.5 dx wide. The scan runs inward from the edge, so oxygen that recovers in an
%               emptied core (no uptake) does not count.
% ========================================================================
[Ny, Nx] = size(c);
[X, Y] = meshgrid(((1:Nx) - 0.5) * dx, ((1:Ny) - 0.5) * dx);
R = sqrt((X - ctr(1)).^2 + (Y - ctr(2)).^2);
w = 0.5 * dx; edges = (floor(R_eff / w):-1:0) * w;               % annuli from the edge inward
cm = arrayfun(@(e) mean(c(R >= e & R < e + w)), edges);
d = nan(1, numel(thresholds));
for k = 1:numel(thresholds)
    i = find(cm < thresholds(k), 1);
    if ~isempty(i), d(k) = R_eff - (edges(i) + w / 2); end
end
end
