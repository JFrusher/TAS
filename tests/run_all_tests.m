%% ========================================================================
% FILE:         tests/run_all_tests.m
% ROLE:         Run every unit and science test with line coverage over src/ and print the gate summary.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — test orchestration (CLAUDE.md section 5, Coverage Gate)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   tests/unit/*.m, tests/science/*.m, tests/helpers/*.m, src/**, config/
%   - Downstream Callers:developer / CI
%   - Coupled Modules:   none
%   - Verification Test: n/a
%
% INPUTS:       none
% OUTPUTS:      results (matlab.unittest.TestResult), coverage.xml (Cobertura) in tests/
% ASSUMPTIONS:  MATLAB R2017b+ (CodeCoveragePlugin + CoberturaFormat); git and dvc on PATH (docs/RUN_RECORDS.md).
% ========================================================================
import matlab.unittest.TestSuite
import matlab.unittest.TestRunner
import matlab.unittest.plugins.CodeCoveragePlugin
import matlab.unittest.plugins.codecoverage.CoberturaFormat

testsDir = fileparts(mfilename('fullpath'));
root = fileparts(testsDir);
addpath(genpath(fullfile(root, 'src')), fullfile(root, 'config'), fullfile(root, 'analysis'), fullfile(testsDir, 'helpers'));

suite = [TestSuite.fromFolder(fullfile(testsDir, 'unit')), TestSuite.fromFolder(fullfile(testsDir, 'science'))];
runner = TestRunner.withTextOutput;
xmlFile = fullfile(testsDir, 'coverage.xml');
runner.addPlugin(CodeCoveragePlugin.forFolder(fullfile(root, 'src'), 'IncludingSubfolders', true, ...
    'Producing', CoberturaFormat(xmlFile)));
results = runner.run(suite);

tok = regexp(fileread(xmlFile), '<coverage[^>]*line-rate="([\d.]+)"', 'tokens', 'once');
fprintf('\nGATE: %d passed, %d failed | line coverage over src/: %.1f%%\n', ...
    nnz([results.Passed]), nnz([results.Failed]), 100 * str2double(tok{1}));
