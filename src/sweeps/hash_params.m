function h = hash_params(params)
%% ========================================================================
% FILE:         src/sweeps/hash_params.m
% ROLE:         Return the SHA-256 hex digest of the JSON-serialized parameter struct.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — provenance utility (FIPS 180-4 SHA-256 via java.security.MessageDigest)
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   config/default_params.m (params)
%   - Downstream Callers:src/sweeps/write_run_manifest.m
%   - Coupled Modules:   none
%   - Verification Test: tests/unit/test_hash_params.m
%
% INPUTS:       params — any jsonencode-able struct
% OUTPUTS:      h — 64-char lowercase hex SHA-256 of jsonencode(params)
% ASSUMPTIONS:  jsonencode keeps field order, so identical structs hash identically.
%               Number formatting is platform-defined, so hashes are comparable within
%               one MATLAB/Octave release, not across them. Needs a JVM.
% ========================================================================
md = javaMethod('getInstance', 'java.security.MessageDigest', 'SHA-256');
bytes = typecast(int8(md.digest(typecast(uint8(jsonencode(params)), 'int8'))), 'uint8');
h = lower(reshape(dec2hex(bytes, 2).', 1, []));
end
