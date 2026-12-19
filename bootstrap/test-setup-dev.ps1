#requires -Version 5.1
$ErrorActionPreference = 'Stop'
$tokens=$null; $errors=$null
$path=Join-Path $PSScriptRoot 'setup-dev.ps1'
$src=Get-Content -LiteralPath $path -Raw -Encoding UTF8
$ast=[System.Management.Automation.Language.Parser]::ParseInput($src,[ref]$tokens,[ref]$errors)
if ($errors.Count) { throw ($errors | Out-String) }
foreach ($f in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst]},$false)) {
    . ([scriptblock]::Create($f.Extent.Text))
}
$mode=''; $calls=[Collections.Generic.List[string]]::new(); $counts=@{}
$has = {param($name) $name -eq 'git.exe'}
$fake = {
    param([string[]]$a)
    if ($a -contains '--accept-package-agreements' -or $a -contains '--accept-source-agreements') { throw 'Unexpected approval flags' }
    if ($a[3] -ne '--exact' -or $a[4] -ne '--source' -or $a[5] -ne 'winget') { throw 'Unexpected filters' }
    $key="$($a[0]):$($a[2])"; $calls.Add($key)
    if (-not $counts.ContainsKey($key)) { $counts[$key]=0 }
    $counts[$key]++
    if ($mode -eq 'allInstalled') { return 0 }
    if ($mode -eq 'unknown') { return 87 }
    if ($a[0] -eq 'install') {
        if ($a -notcontains '--no-upgrade') { throw 'Missing no-upgrade flag' }
        if ($mode -eq 'fail') { return 5 }
        return 0
    }
    if ($mode -eq 'postFail' -or $counts[$key] -eq 1) { return -1978335212 }
    return 0
}
function Check([bool]$ok,[string]$label) { if (-not $ok) { throw $label }; $label }
$approve={param($id) $true}; $deny={param($id) $false}
$rows=@(Invoke-BootstrapPlan $false $true $has $fake $approve)
Check ($calls.Count -eq 0 -and $rows.Count -eq 9 -and @($rows | Where-Object State -eq 'PLAN').Count -eq 8) PLAN
$rows=@(Invoke-BootstrapPlan $true $false $has $fake $approve)
Check ($calls.Count -eq 0 -and @($rows | Where-Object State -eq 'BLOCKED').Count -eq 8) MISSING_WINGET
$rows=@(Invoke-BootstrapPlan $true $true $has $fake $deny)
Check ($calls.Count -eq 0 -and @($rows | Where-Object State -eq 'NOT_RUN').Count -eq 8) DECLINED
foreach ($pair in @(@('allInstalled','SKIP_PRESENT',8),@('unknown','BLOCKED',8),@('fail','FAIL',16),@('postFail','BLOCKED',24),@('installOk','INSTALLED',24))) {
    $mode=$pair[0]; $calls.Clear(); $counts.Clear()
    $rows=@(Invoke-BootstrapPlan $true $true $has $fake $approve)
    Check ($calls.Count -eq $pair[2] -and @($rows[1..8] | Where-Object State -eq $pair[1]).Count -eq 8 -and $rows[0].State -eq 'SKIP_PRESENT') $mode
}
'FIXTURES_OK 8'
