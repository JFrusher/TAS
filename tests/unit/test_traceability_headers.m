%% ========================================================================
% FILE:         tests/unit/test_traceability_headers.m
% ROLE:         Unit-test every branch and edge case of every src/**/*.m header and CITATION.bib / docs/PARAMETER_TABLE.md.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — unit test (see the module header for physics citations)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   every src/**/*.m header and CITATION.bib / docs/PARAMETER_TABLE.md, tests/helpers/small_test_params.m
%   - Downstream Callers:tests/run_all_tests.m
%   - Coupled Modules:   none
%   - Verification Test: (this file)
% ========================================================================
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'tests', 'helpers'));

bib = fileread(fullfile(root, 'CITATION.bib'));
table = fileread(fullfile(root, 'docs', 'PARAMETER_TABLE.md'));
bibkeys = regexp(bib, '@\w+\{(\w+),', 'tokens'); bibkeys = [bibkeys{:}];
files = dir(fullfile(root, 'src', '**', '*.m'));
assert(numel(files) > 0);

%% Every src file carries the mandatory header and names its own path
need = {'% FILE:', '% ROLE:', 'SCIENTIFIC CITATIONS', 'CODEBASE LINKS', 'Upstream Inputs:', ...
        'Downstream Callers:', 'Verification Test:', '% INPUTS:', '% OUTPUTS:', '% ASSUMPTIONS:'};
for k = 1:numel(files)
    txt = fileread(fullfile(files(k).folder, files(k).name));
    bars = strfind(txt, '% ====');
    hdr = txt(1:bars(end) + 4);
    for n = 1:numel(need)
        assert(~isempty(strfind(hdr, need{n})), sprintf('%s missing "%s"', files(k).name, need{n}));
    end
    rel = strrep(fullfile(files(k).folder, files(k).name), [root, filesep], '');
    tok = regexp(hdr, '% FILE:\s+(\S+)', 'tokens', 'once');
    assert(strcmp(tok{1}, strrep(rel, '\', '/')), sprintf('FILE field %s ~= %s', tok{1}, rel));
end

%% Every cited [Key] resolves in CITATION.bib and is listed in PARAMETER_TABLE.md
for k = 1:numel(files)
    keys = regexp(fileread(fullfile(files(k).folder, files(k).name)), '\[([A-Z][A-Za-z]+\d{4})\]', 'tokens');
    for n = 1:numel(keys)
        assert(any(strcmp(keys{n}{1}, bibkeys)), sprintf('%s cites unknown [%s]', files(k).name, keys{n}{1}));
        assert(~isempty(strfind(table, keys{n}{1})), sprintf('[%s] missing from PARAMETER_TABLE.md', keys{n}{1}));
    end
end

%% Every .bib entry has a DOI
assert(numel(regexp(bib, 'doi\s*=', 'match')) == numel(bibkeys));
