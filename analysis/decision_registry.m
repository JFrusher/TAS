function d = decision_registry()
%% ========================================================================
% FILE:         analysis/decision_registry.m
% ROLE:         List the modelling decisions and the recorded runs that are their evidence (data only, no computation).
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - [Mombach2005] Mombach et al. (2005). Physica A 352(2-4):525-534. DOI: 10.1016/j.physa.2005.02.008
%                | Used for: literature gamma values (sigma/eta R^2/6 at R = 0.55 mm, docs/LITERATURE_NOTES.md)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   results/run_log.csv run_ids, docs/EXPERIMENT_LOG.md entry titles
%   - Downstream Callers:analysis/build_decision_evidence.m
%   - Coupled Modules:   none
%   - Verification Test: tests/unit/test_decision_stats.m (every run_id listed here exists in results/)
%
% OUTPUTS:      d — struct array: id, title, question, log_entry (start of the EXPERIMENT_LOG title), kind
%               ('seeds' | 'dose' | 'identity' | 'gamma_range'), runs (cellstr of run_ids), extra (kind-specific)
% ASSUMPTIONS:  Add a decision here when it is made; add its replicate runs as they are recorded.
% ========================================================================
P = '20261130T185717Z_8115acdb'; Q = '20261130T185500Z_5df5b019'; R = '20261130T185726Z_137120d3';
S = '20261130T185544Z_355274eb'; T = '20261130T185629Z_37f1fb8b';
U = '20261130T211319Z_5df5b019'; V = '20261130T211903Z_b5e776c2';
X = '20261201T001634Z_1dbd36fd'; Y = '20261201T001515Z_49eec00d';     % gamma 1e-4, seeds 2, 3
Z = '20261201T001321Z_1bf9238a'; N27 = '20261201T001438Z_a807d1f6';   % gamma 3e-4, seeds 2, 3
W = '20261201T050448Z_93eabbce';                                     % dx 10 um, seed 1
N28 = '20261201T080218Z_64d07bf7';                                  % void-collapse diagnostic, per-step history
d = struct('id', {}, 'title', {}, 'question', {}, 'log_entry', {}, 'kind', {}, 'runs', {}, 'extra', {});
d(end + 1) = struct('id', 'D1', 'title', 'Gate 1 holds across seeds at the defaults', ...
    'question', 'Does every seed show a dormant window (D 1-2 mm, |dR/dt| < 0.2 um/h, >= 200 h)? Q is replaced by U (same seed, crash fixed).', ...
    'log_entry', '2026-11-30 — New defaults', 'kind', 'seeds', 'runs', {{P, R, U}}, 'extra', []);
d(end + 1) = struct('id', 'D2', 'title', 'Surface tension sets the dormancy length', ...
    'question', 'Does the dormant window lengthen with gamma, beyond seed-to-seed spread?', ...
    'log_entry', '2026-12-01 — Gamma replicates', 'kind', 'dose', 'runs', {{V, P, R, U, S, X, Y, T, Z, N27}}, 'extra', []);
d(end + 1) = struct('id', 'D3', 'title', 'Main-body-only tissue flow fixes the run Q crash without changing the pre-shedding trajectory', ...
    'question', 'Are Q (old code) and U (fixed code, same seed) identical until the first shed cell?', ...
    'log_entry', '2026-11-30 — Main-body-only tissue flow', 'kind', 'identity', 'runs', {{Q, U}}, ...
    'extra', struct('t_first_shed_h', 576));        % first snapshot with an isolated cell in Q (run log entry P-T)
d(end + 1) = struct('id', 'D4', 'title', 'gamma becomes a Phase 2 sweep axis over [3e-5, 3.7e-4] mm^3/h', ...
    'question', 'Where do tested values, the Gate 1 minimum, the stability bound and measured tissue values lie?', ...
    'log_entry', '', 'kind', 'gamma_range', 'runs', {{V, P, S, T}}, ...
    'extra', struct('gate_min', 3e-5, 'lit', struct('name', {'neural retina', 'hydra (\sigma assumed)'}, 'gamma', {1.8e-4, 6.1e-3})));
d(end + 1) = struct('id', 'D5', 'title', 'Grid refinement (dx 20 -> 10 um): dormant window converged, onset within one snapshot', ...
    'question', 'Does run W at dx 10 um reproduce the dx 20 um seed spread (P, R, U) in window, D in window, onset and mode?', ...
    'log_entry', '2026-12-01 — Grid refinement', 'kind', 'grid', 'runs', {{P, R, U, W}}, 'extra', []);
d(end + 1) = struct('id', 'D6', 'title', 'The late necrosis wave is a one-step collapse of a sealed cavity by tissue flow', ...
    'question', 'Does an enclosed void appear and vanish in one flow step just before the synchronous anoxia and necrosis?', ...
    'log_entry', '2026-12-01 — Void-collapse diagnostic', 'kind', 'trace', 'runs', {{N28}}, 'extra', []);
end
