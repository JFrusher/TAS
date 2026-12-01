function s = load_run_series(run_dir)
%% ========================================================================
% FILE:         analysis/load_run_series.m
% ROLE:         Read one run folder (any recorded format) into a uniform time series of diameter and snapshots.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — data adapter
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   results/runs/<run_id>/{snapshots.mat | crash_state*.mat | runD_end.mat | snaps_runE.mat | *.log}
%   - Downstream Callers:analysis/build_report_pack.m
%   - Coupled Modules:   analysis/plot_run_comparison.m
%   - Verification Test: tests/unit/test_report_pack.m
%
% INPUTS:       run_dir — results/runs/<run_id>
% OUTPUTS:      s.t [h], s.D [mm] (column vectors, may be empty), s.snapshots struct array
%               (t [h], cells, c), s.source — which file the series came from
% ASSUMPTIONS:  First match wins: standard 'results' struct (runner) > legacy history variables
%               (run D 'h', run E 'hist') > crash snapshots ('snapsH' + 'prev', runs H/J; 'prev', run F) > the
%               't= ... D= ...' lines of the run's .log. Diameters keep the R_eff definition of the
%               run that produced them (see manifest metrics.R_eff_metric).
% ========================================================================
s = struct('t', zeros(0, 1), 'D', zeros(0, 1), 'snapshots', struct('t', {}, 'cells', {}, 'c', {}), 'source', 'none');
mats = dir(fullfile(run_dir, '*.mat'));
for k = 1:numel(mats)
    f = fullfile(run_dir, mats(k).name);
    w = whos('-file', f);
    v = {w.name};
    if any(strcmp(v, 'results'))
        S = load(f, 'results'); h = S.results.history;
        s = finish(s, [h.t], 2 * [h.R_eff], S.results.snapshots, mats(k).name);
        return;
    elseif any(strcmp(v, 'hist')) && any(strcmp(v, 'snaps'))          % run E
        S = load(f, 'hist', 'snaps');
        s = finish(s, [S.hist.t], 2 * [S.hist.R_eff], S.snaps, mats(k).name);
        return;
    elseif any(strcmp(v, 'h')) && any(strcmp(v, 's'))                 % run D end state
        S = load(f, 'h', 's');
        snap = struct('t', S.s.t, 'cells', S.s.cells, 'c', S.s.fields.c);
        s = finish(s, [S.h.t], 2 * [S.h.R_eff], snap, mats(k).name);
        return;
    elseif any(strcmp(v, 'snapsH'))                                    % runs H, J crash states
        S = load(f, 'snapsH', 'prev');
        st = [S.snapsH, {S.prev}];
        snaps = cellfun(@(x) struct('t', x.t, 'cells', x.cells, 'c', x.fields.c), st);
        s = finish(s, [], [], snaps, mats(k).name);
        break;                                                         % diameters still come from the log
    elseif any(strcmp(v, 'prev'))                                      % run F crash state: last good state only
        S = load(f, 'prev');
        s = finish(s, [], [], struct('t', S.prev.t, 'cells', S.prev.cells, 'c', S.prev.fields.c), mats(k).name);
        break;
    end
end
logs = dir(fullfile(run_dir, '*.log'));
for k = 1:numel(logs)
    tok = regexp(fileread(fullfile(run_dir, logs(k).name)), 't\s*=\s*(\d+)[^\n]*?D\s*=\s*([\d.]+)', 'tokens');
    if ~isempty(tok)
        v = str2double(vertcat(tok{:}));
        s.t = v(:, 1); s.D = v(:, 2);
        if strcmp(s.source, 'none'), s.source = logs(k).name; else, s.source = [s.source ' + ' logs(k).name]; end
        return;
    end
end
end

function s = finish(s, t, D, snaps, src)
s.t = t(:); s.D = D(:);
s.snapshots = arrayfun(@(x) struct('t', x.t, 'cells', x.cells, 'c', x.c), snaps);
s.source = src;
end
