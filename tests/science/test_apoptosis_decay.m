%% ========================================================================
% FILE:         tests/science/test_apoptosis_decay.m
% ROLE:         Check the apoptosis rule is a constant hazard: surviving viable fraction follows exp(-k_apo*t).
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Holmgren1995] Holmgren et al. (1995). Nat. Med. 1(2):149-153. DOI: 10.1038/nm0295-149
%                | Used for: apoptosis as a first-order loss of viable cells
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/abm/apply_apoptosis.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   tests/unit/test_apply_apoptosis.m
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));
p = small_test_params(); p.abm.k_apo = 0.02;
n = 1e5; rng(1, 'twister');
cells.state = ones(n, 1, 'uint8');
steps = round(48 / p.time.dt_bio);
for s = 1:steps, cells = apply_apoptosis(cells, p); end
f = nnz(cells.state ~= 3) / n; fa = exp(-p.abm.k_apo * 48);
sd = sqrt(fa * (1 - fa) / n);
fprintf('Apoptosis: surviving fraction %.4f vs exp(-k t) = %.4f (%.1f sd)\n', f, fa, abs(f - fa) / sd);
assert(abs(f - fa) < 4 * sd);
