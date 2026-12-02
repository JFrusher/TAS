%% ========================================================================
% FILE:         tests/unit/test_update_host_bed.m
% ROLE:         Unit-test every branch and edge case of src/vasculature/update_host_bed.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/update_host_bed.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

%% Footprint loses host bed, including a packing gap inside it; outside keeps its value
p = small_test_params();                              % dx 20 um: closing is the 3x3 stencil
hb = ones(9);
g.phi_total = zeros(9); g.phi_total(3:7, 3:7) = 1; g.phi_total(5, 5) = 0;   % one-pixel gap between cells
q = p; q.pde.k_reg = Inf;                              % immediate regression (the rule before 2026-12-02)
out = update_host_bed(hb, g, q);
assert(all(all(out(3:7, 3:7) == 0)));                 % gap closed: no host bed survives inside
f = exp(-p.pde.k_reg * p.time.dt_bio); assert(f < 1);
o2 = hb; for s = 1:5, o2 = update_host_bed(o2, g, p); end
assert(all(all(abs(o2(3:7, 3:7) - f^5) < 1e-12)));     % covered bed decays exponentially at k_reg
assert(all(o2(1, :) == 1));                           % uncovered bed unchanged
q.pde.k_reg = 0; assert(isequal(update_host_bed(hb, g, q), hb));   % k_reg = 0: no regression
assert(all(out(1, :) == 1) && all(out(:, 1) == 1));     % host tissue untouched

%% Irreversible: a regressed pixel stays 0 after the tumor leaves
g.phi_total(:) = 0;
assert(isequal(update_host_bed(out, g, p), out));
