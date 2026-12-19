#requires -Version 5.1
[CmdletBinding(SupportsShouldProcess = $true)]
param([switch]$Apply)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

function Get-BootstrapPackages {
    @(
        @{ Id = 'Git.Git'; Exes = @('git.exe') },
        @{ Id = 'GitHub.cli'; Exes = @('gh.exe') },
        @{ Id = 'Python.Python.3.13'; Exes = @('python3.13.exe', 'python.exe', 'py.exe') },
        @{ Id = 'astral-sh.uv'; Exes = @('uv.exe') },
        @{ Id = 'OpenJS.NodeJS.LTS'; Exes = @('node.exe') },
        @{ Id = 'Microsoft.VisualStudioCode'; Exes = @('code.cmd', 'code.exe') },
        @{ Id = 'Microsoft.PowerShell'; Exes = @('pwsh.exe') },
        @{ Id = 'BurntSushi.ripgrep.MSVC'; Exes = @('rg.exe') },
        @{ Id = 'jqlang.jq'; Exes = @('jq.exe') }
    )
}

function Invoke-BootstrapPlan {
    param(
        [bool]$WriteMode,
        [bool]$WinGetPresent,
        [scriptblock]$HasApp,
        [scriptblock]$RunWinGet,
        [scriptblock]$Approve
    )
    foreach ($p in Get-BootstrapPackages) {
        $state = 'PLAN'
        $detail = 'No PATH candidate; check exact package inventory before installing.'
        $code = $null
        try {
            $present = @($p.Exes | Where-Object { & $HasApp $_ }).Count -gt 0
            if ($present) {
                $state = 'SKIP_PRESENT'
                $detail = 'PATH candidate exists; its version is not asserted.'
            } elseif ($WriteMode) {
                if (-not $WinGetPresent) {
                    $state = 'BLOCKED'
                    $detail = 'WinGet missing.'
                } elseif (-not (& $Approve $p.Id)) {
                    $state = 'NOT_RUN'
                    $detail = 'Not approved.'
                } else {
                    $filter = @('--id', $p.Id, '--exact', '--source', 'winget')
                    $listArgs = @('list') + $filter + @('--include-unknown', '--disable-interactivity')
                    $code = [int](& $RunWinGet $listArgs)
                    if ($code -eq 0) {
                        $state = 'SKIP_PRESENT'
                        $detail = 'Exact WinGet inventory match.'
                    } elseif ($code.ToString('X8') -ne '8A150014') {
                        $state = 'BLOCKED'
                        $detail = 'Inventory failed; do not assume the package is absent.'
                    } else {
                        $code = [int](& $RunWinGet (@('install') + $filter + @('--no-upgrade')))
                        if ($code -ne 0) {
                            $state = 'FAIL'
                            $detail = 'Installer returned nonzero; check local output.'
                        } else {
                            $code = [int](& $RunWinGet $listArgs)
                            if ($code -eq 0) {
                                $state = 'INSTALLED'
                                $detail = 'Inventory confirmed; verify the command in a new terminal.'
                            } else {
                                $state = 'BLOCKED'
                                $detail = 'Installation not confirmed by inventory.'
                            }
                        }
                    }
                }
            }
        } catch {
            $state = 'BLOCKED'
            $detail = 'Local check failed; no automatic retry.'
        }
        [pscustomobject]@{ PackageId = $p.Id; State = $state; Detail = $detail; ExitCode = $code }
    }
}

$winget = Get-Command 'winget.exe' -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
$hasApp = {
    param($Name)
    $app = Get-Command $Name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    $null -ne $app -and $app.Source -notlike '*\Microsoft\WindowsApps\*'
}
$invokeWinGet = {
    param([string[]]$NativeArgs)
    # Let the Windows process report failure through its exit code.
    $PSNativeCommandUseErrorActionPreference = $false
    $ErrorActionPreference = 'Continue'
    & $winget.Source @NativeArgs | Out-Host
    return [int]$LASTEXITCODE
}
$approve = { param($Id) $PSCmdlet.ShouldProcess($Id, 'Check inventory and install only if absent') }
$rows = @(Invoke-BootstrapPlan -WriteMode:([bool]$Apply -and -not $WhatIfPreference) -WinGetPresent:($null -ne $winget) -HasApp $hasApp -RunWinGet $invokeWinGet -Approve $approve)
$manual = @(
    [pscustomobject]@{ PackageId = 'ChatGPT / Codex CLI'; State = 'MANUAL'; Detail = 'Use official app setup, verify sign-in and smoke-test separately.'; ExitCode = $null }
    [pscustomobject]@{ PackageId = 'GitHub sign-in'; State = 'MANUAL'; Detail = 'Complete sign-in as the account owner. Do not copy credentials.'; ExitCode = $null }
)
($rows + $manual) | Format-Table PackageId, State, Detail, ExitCode -AutoSize -Wrap | Out-Host
if (@($rows | Where-Object State -in 'BLOCKED', 'FAIL', 'NOT_RUN').Count -gt 0) { exit 1 }
exit 0
