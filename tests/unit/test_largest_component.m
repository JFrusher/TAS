%% ========================================================================
% FILE:         tests/unit/test_largest_component.m
% ROLE:         Unit-test every branch and edge case of src/abm/largest_component.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/largest_component.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')));

%% Empty mask: all false, same size
m = largest_component(false(5, 7));
assert(isequal(size(m), [5 7]) && ~any(m(:)));

%% Body plus a lone pixel and a diagonal neighbour: only the body is kept (4-connectivity)
mask = false(12);
mask(3:8, 3:8) = true;                                   % 36-pixel body
mask(9, 9) = true;                                       % diagonal touch only: separate
mask(11, 2) = true;                                      % lone pixel
body = false(12); body(3:8, 3:8) = true;
assert(isequal(largest_component(mask), body));

%% Non-convex (U-shaped) component is labelled as one; no wrap across the grid edge
mask = false(10);
mask(1:10, 1) = true; mask(10, 1:10) = true; mask(1:10, 10) = true;   % U along three edges: 28 pixels
U = mask;
mask(4:5, 4:5) = true;                                                % 4-pixel island
assert(isequal(largest_component(mask), U));
