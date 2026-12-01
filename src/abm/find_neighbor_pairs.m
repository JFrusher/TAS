function [I, J] = find_neighbor_pairs(pos, h)
%% ========================================================================
% FILE:         src/abm/find_neighbor_pairs.m
% ROLE:         List every unordered cell pair closer than h using a uniform bin grid.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — pure numerical utility (cell-list neighbour search)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/compute_solid_stress.m (positions, cutoff)
%   - Downstream Callers:src/abm/compute_solid_stress.m
%   - Coupled Modules:   none
%   - Verification Test: tests/test_seed_determinism.m
%
% INPUTS:       pos [N x 2] mm; h cutoff [mm]
% OUTPUTS:      I, J [M x 1] indices with I < J and |pos(I)-pos(J)| < h
% ASSUMPTIONS:  Bins of width h, so all partners lie in the 3x3 bin block. A one-bin
%               padding ring keeps neighbour keys in range without bounds checks.
% ========================================================================
N = size(pos, 1);
b = floor(pos / h);
bx = b(:, 1) - min(b(:, 1)) + 2;
by = b(:, 2) - min(b(:, 2)) + 2;
nbx = max(bx) + 1;
nb = (max(by) + 1) * nbx;
key = (by - 1) * nbx + bx;

[ks, ord] = sort(key);
cnt = accumarray(ks, 1, [nb, 1]);
first = cumsum([1; cnt(1:end-1)]);
slot = (1:N)' - first(ks) + 1;
table = zeros(nb, max(cnt));
table(sub2ind(size(table), ks, slot)) = ord;

I = []; J = [];
self = repmat((1:N)', 1, size(table, 2));
for oy = -1:1
    for ox = -1:1
        Jc = table(key + oy * nbx + ox, :);
        m = Jc > self;
        I = [I; self(m)]; %#ok<AGROW>
        J = [J; Jc(m)];   %#ok<AGROW>
    end
end
near = sum((pos(I, :) - pos(J, :)).^2, 2) < h^2;
I = I(near);
J = J(near);
end
