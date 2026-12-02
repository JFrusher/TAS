%% ========================================================================
% FILE:         tests/unit/test_readme_assets.m
% ROLE:         Unit test: README figure scripts write their files from a small synthetic snapshot series, the
%               animation has one frame per snapshot, and a missing snapshot time raises the documented error.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — test of visualization code
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   analysis/{draw_tumour_vessels, plot_vessel_snapshots, plot_domain_fields,
%                        write_growth_animation}.m, tests/helpers/{make_vessel_graph, small_test_params}.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   analysis/build_readme_assets.m (runs the same scripts on recorded data)
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'analysis'), fullfile(root, 'tests', 'helpers'));
p = small_test_params(); d = p.domain; out = tempname(); mkdir(out);
v = make_vessel_graph([0.1 0.1; 0.1 0.9; 0.5 0.5], [1 2; 2 3], [0.01; 0.004]);   % one parent-like segment, one sprout
v.nodes.is_parent(:) = [true; true; false]; v.edges.Q = [1e-5; 0];
cells = struct('pos', [0.5 0.5; 0.52 0.5; 0.5 0.52], 'state', [1; 2; 3]);
snap = struct('t', {12, 24}, 'cells', cells, 'vessels', v, 'c', ones(d.Ny, d.Nx), 'v', zeros(d.Ny, d.Nx));
plot_vessel_snapshots(snap, p, [12 24], fullfile(out, 'h.png'));
plot_domain_fields(snap(1), p, fullfile(out, 'f.png'));
write_growth_animation(snap, p, fullfile(out, 'g.gif'), 0.1);
for f = {'h.png', 'h.pdf', 'f.png', 'f.pdf', 'g.gif'}
    assert(exist(fullfile(out, f{1}), 'file') == 2);
end
assert(numel(imfinfo(fullfile(out, 'g.gif'))) == 2);                   % one frame per snapshot
try
    plot_vessel_snapshots(snap, p, 36, fullfile(out, 'x.png')); error('no error');
catch err
    assert(strcmp(err.identifier, 'plot_vessel_snapshots:time'));
end
rmdir(out, 's');
