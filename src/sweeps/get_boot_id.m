function id = get_boot_id()
%% ========================================================================
% FILE:         src/sweeps/get_boot_id.m
% ROLE:         Return a string that identifies the current boot of this machine.
%
% SCIENTIFIC CITATIONS (Literature & Equations):
%   - None — orchestration utility
%
% CODEBASE LINKS (Upstream / Downstream Traceability):
%   - Upstream Inputs:   Linux /proc/sys/kernel/random/boot_id; Windows PowerShell Win32_OperatingSystem
%   - Downstream Callers:experiments/run_phase_sweep.m (tags launches so a restart does not count as a failure)
%   - Coupled Modules:   src/sweeps/is_job_alive.m
%   - Verification Test: tests/unit/test_get_boot_id.m
%
% INPUTS:       none
% OUTPUTS:      id — non-empty char, the same for every call within one boot, different after a restart
% ASSUMPTIONS:  Linux or Windows; any other system errors (get_boot_id:platform). Windows uses the last boot
%               time, which differs between boots. A failed query errors (get_boot_id:failed).
% ========================================================================
if ispc()
    [st, out] = system('powershell -NoProfile -Command "(Get-CimInstance Win32_OperatingSystem).LastBootUpTime.ToString(''o'')"');
elseif exist('/proc/sys/kernel/random/boot_id', 'file')
    st = 0; out = fileread('/proc/sys/kernel/random/boot_id');
else
    error('get_boot_id:platform', 'Only Linux and Windows are supported.');
end
id = strtrim(out);
if st ~= 0 || isempty(id)
    error('get_boot_id:failed', 'Could not read the boot id: %s', id);
end
end
