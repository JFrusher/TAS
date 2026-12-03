%% ========================================================================
% FILE:         tests/unit/test_compute_vessel_source_map.m
% ROLE:         Unit-test every branch and edge case of src/vasculature/compute_vessel_source_map.m.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   src/vasculature/compute_vessel_source_map.m, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

p = small_test_params();
cell_of = @(v, n) sub2ind([p.domain.Ny p.domain.Nx], floor(v.nodes.pos(n, 2) / p.domain.dy) + 1, floor(v.nodes.pos(n, 1) / p.domain.dx) + 1);

%% Parents: weight 1 in both modes, whatever their flow
m = compute_vessel_source_map(init_host_vessels(p), p, 'perfused');
cols = floor(p.vasc.x_parent / p.domain.dx) + 1;
assert(isequal(find(any(m, 1)), cols) && all(all(m(:, cols) == 1)) && nnz(m) == 2 * p.domain.Ny);
assert(isequal(compute_vessel_source_map(init_host_vessels(p), p, 'all'), m));

%% No parents and no flow: nothing perfused; 'all' still sees the endothelium
v = init_host_vessels(p); v.nodes.is_parent(:) = false; v.edges.Q(:) = 0;
assert(nnz(compute_vessel_source_map(v, p, 'perfused')) == 0);
assert(nnz(compute_vessel_source_map(v, p, 'all')) == 2 * p.domain.Ny);

%% Blind sprout (4 um): absent from 'perfused', weight 0.4 in 'all'; with flow, 0.4 in 'perfused'
v = init_host_vessels(p);
[v, a] = add_vessel_segment(v, 10, v.nodes.pos(10, :) + [0.1 0], 0.004);
v.edges.Q(:) = 0; v.edges.Q(end) = 1e-19;                % round-off only
assert(nnz(compute_vessel_source_map(v, p, 'perfused')) == 2 * p.domain.Ny);
mall = compute_vessel_source_map(v, p, 'all');
assert(abs(mall(cell_of(v, a)) - 0.4) < 1e-12 && mall(cell_of(v, 10)) == 1);   % the parent node keeps its largest weight
v.edges.Q(end) = 1e-5;                                   % now carrying flow
m = compute_vessel_source_map(v, p, 'perfused');
assert(nnz(m) == 2 * p.domain.Ny + 1 && abs(m(cell_of(v, a)) - 0.4) < 1e-12);

%% Compressed parent segment: weight follows r_eff; a closed one (r_eff 0) supplies nothing
v = init_host_vessels(p); v.edges.r_eff(:) = 0.5 * p.vasc.r0_vessel;
assert(all(nonzeros(compute_vessel_source_map(v, p, 'perfused')) == 0.5));
v.edges.r_eff(:) = 0;
assert(nnz(compute_vessel_source_map(v, p, 'perfused')) == 0);

%% Unweighted (ablations A5/A6): perfused selection, every open segment at weight 1, closed segments excluded
v = init_host_vessels(p);
[v, a] = add_vessel_segment(v, 10, v.nodes.pos(10, :) + [0.1 0], 0.004);
v.edges.Q(:) = 0; v.edges.Q(end) = 1e-19;                % blind
assert(isequal(compute_vessel_source_map(v, p, 'perfused_unweighted'), compute_vessel_source_map(init_host_vessels(p), p, 'perfused')));
v.edges.Q(end) = 1e-5;                                   % carrying flow: weight 1, not 0.4
m = compute_vessel_source_map(v, p, 'perfused_unweighted');
assert(nnz(m) == 2 * p.domain.Ny + 1 && m(cell_of(v, a)) == 1);
v.edges.r_eff(1:end - 1) = 0.5 * p.vasc.r0_vessel;      % compressed parents: still weight 1
assert(all(nonzeros(compute_vessel_source_map(v, p, 'perfused_unweighted')) == 1));
v.edges.r_eff(:) = 0;                                    % closed: nothing
assert(nnz(compute_vessel_source_map(v, p, 'perfused_unweighted')) == 0);

%% Defaults select the radius-weighted rules
assert(strcmp(p.vasc.o2_map, 'perfused') && strcmp(p.vasc.vegf_map, 'all'));

%% Unknown selection: error
try
    compute_vessel_source_map(v, p, 'tips'); error('no error');
catch e
    assert(strcmp(e.identifier, 'compute_vessel_source_map:which'));
end
fprintf('test_compute_vessel_source_map: passed\n');
