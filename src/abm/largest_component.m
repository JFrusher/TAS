function main = largest_component(mask)
%% ========================================================================
% FILE:         src/abm/largest_component.m
% ROLE:         Keep only the largest 4-connected component of a logical grid mask.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — pure numerical utility (connected-component labelling by label propagation)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/compute_tumor_masks.m (enclosed mask)
%   - Downstream Callers:src/abm/apply_tissue_flow.m
%   - Coupled Modules:   none
%   - Verification Test: tests/unit/test_largest_component.m
%
% INPUTS:       mask [Ny x Nx] logical
% OUTPUTS:      main [Ny x Nx] logical, the largest 4-connected component (ties: lowest label); all false if mask is empty
% ASSUMPTIONS:  Each pixel takes the max label of itself and its 4 neighbours until nothing changes;
%               the zero frame stops labels wrapping across the grid edge.
% ========================================================================
if ~any(mask(:))
    main = false(size(mask));
    return;
end
L = zeros(size(mask) + 2);
L(2:end-1, 2:end-1) = reshape(1:numel(mask), size(mask)) .* mask;
in = L > 0;
prev = [];
while ~isequal(L, prev)
    prev = L;
    L = max(cat(3, L, circshift(L, 1, 1), circshift(L, -1, 1), circshift(L, 1, 2), circshift(L, -1, 2)), [], 3) .* in;
end
L = L(2:end-1, 2:end-1);
u = unique(L(mask));
[~, k] = max(histc(L(mask), u));                      % pixels per label
main = L == u(k);
end
