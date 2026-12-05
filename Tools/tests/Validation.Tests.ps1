<#
.SYNOPSIS
Tests RedHome validation engine binding, offline vs sibling behavior, and bounded first-party GitHub blob link checks.
#>
#Requires -Version 7.0
[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../..'))
Import-Module (Join-Path $repoRoot 'Tools/WikiValidation.psm1') -Force

$fixturesParent = Join-Path $repoRoot '.build/test-fixtures'
[void][IO.Directory]::CreateDirectory($fixturesParent)
$fixtureRoot = Join-Path $fixturesParent ('validation-' + [Guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($fixtureRoot)

function Assert-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) { throw "Assertion failed: $Message" }
}

function Copy-DirectoryFiltered {
    param(
        [Parameter(Mandatory)][string]$Source,
        [Parameter(Mandatory)][string]$Destination,
        [string[]]$ExcludeTopLevel = @()
    )

    [void][IO.Directory]::CreateDirectory($Destination)
    foreach ($entry in Get-ChildItem -LiteralPath $Source -Force) {
        if ($ExcludeTopLevel -contains $entry.Name) { continue }
        $target = Join-Path $Destination $entry.Name
        if ($entry.PSIsContainer) {
            Copy-Item -LiteralPath $entry.FullName -Destination $target -Recurse -Force
        } else {
            Copy-Item -LiteralPath $entry.FullName -Destination $target -Force
        }
    }
}

function Invoke-PwshScript {
    param(
        [Parameter(Mandatory)][string]$ScriptPath,
        [string[]]$Arguments = @()
    )

    $output = (& pwsh -NoProfile -File $ScriptPath @Arguments 2>&1 | Out-String -Width 4096)
    return [pscustomobject]@{
        ExitCode = $LASTEXITCODE
        Output   = $output
    }
}

function Initialize-TestGitRepo {
    param([Parameter(Mandatory)][string]$Path)

    [void][IO.Directory]::CreateDirectory($Path)
    & git -C $Path init --quiet --initial-branch=main
    if ($LASTEXITCODE -ne 0) { throw "git init failed for $Path" }
    & git -C $Path config user.name 'RedHome Test'
    & git -C $Path config user.email 'test@example.invalid'
}

try {
    $expectedPin = [string](Get-Content -LiteralPath (Join-Path $repoRoot '.ci/project.json') -Raw | ConvertFrom-Json).engine.ref
    Assert-True ($expectedPin -cmatch '^[0-9a-f]{40}$') 'Expected full 40-char engine.ref in .ci/project.json'

    $layoutWorkspace = Join-Path $fixtureRoot 'fresh-layout'
    $layoutRedHome = Join-Path $layoutWorkspace 'RedHome'
    Copy-DirectoryFiltered -Source $repoRoot -Destination $layoutRedHome -ExcludeTopLevel @('.git', '.build', '.ci-engine')
    Copy-Item -LiteralPath (Join-Path $repoRoot '.ci-engine') -Destination (Join-Path $layoutRedHome '.ci-engine') -Recurse -Force

    # 1. Clean detached .ci-engine binding at .ci/project.json ref passes in a fresh layout (offline, no siblings).
    $resValid = Invoke-PwshScript -ScriptPath (Join-Path $layoutRedHome 'validate.ps1')
    Assert-True ($resValid.ExitCode -eq 0) "Expected clean detached .ci-engine layout to pass validate.ps1. Output:`n$($resValid.Output)"
    Assert-True ($resValid.Output -match 'RedHome validation passed') "Expected pass summary in validate.ps1 output:`n$($resValid.Output)"

    # 3. Missing sibling fails -CheckSiblings while offline validate.ps1 (without -CheckSiblings) still passes.
    $resMissingSibling = Invoke-PwshScript -ScriptPath (Join-Path $layoutRedHome 'validate.ps1') -Arguments @('-CheckSiblings')
    Assert-True ($resMissingSibling.ExitCode -ne 0) 'Expected -CheckSiblings to fail when siblings are absent.'
    Assert-True ($resMissingSibling.Output -match 'DxUi|RedSalamander|missing|not found|Agent guidance validation failed') `
        "Expected missing-sibling failure details, got:`n$($resMissingSibling.Output)"

    # 2. Wrong .ci-engine pin produces the actionable refusal and nonzero exit.
    $engineDir = Join-Path $layoutRedHome '.ci-engine'
    & git -C $engineDir config user.name 'RedHome Test'
    & git -C $engineDir config user.email 'test@example.invalid'
    & git -C $engineDir commit --quiet --allow-empty -m 'test wrong pin'
    if ($LASTEXITCODE -ne 0) { throw 'Failed to create dummy commit in fixture .ci-engine' }
    $wrongHead = (& git -C $engineDir rev-parse HEAD).Trim()
    Assert-True ($wrongHead -cne $expectedPin) 'Dummy commit must differ from pinned engine.ref'

    $resWrongPin = Invoke-PwshScript -ScriptPath (Join-Path $layoutRedHome 'validate.ps1')
    Assert-True ($resWrongPin.ExitCode -ne 0) 'Expected wrong .ci-engine pin to fail with nonzero exit.'
    $normalizedWrongPin = $resWrongPin.Output -replace '\s+', ' '
    Assert-True ($normalizedWrongPin.Contains($expectedPin)) "Expected actionable refusal naming pin $expectedPin, got:`n$($resWrongPin.Output)"
    Assert-True ($normalizedWrongPin -match 'git -C \.ci-engine fetch origin') "Expected actionable git checkout guidance, got:`n$($resWrongPin.Output)"

    # 4. Bounded Test-FirstPartyGitHubBlobLinks accepts valid committed ref/path and rejects broken ref or missing path offline.
    $blobWorkspace = Join-Path $fixtureRoot 'blob-links'
    $blobRedHome = Join-Path $blobWorkspace 'RedHome'
    $blobDxUi = Join-Path $blobWorkspace 'DxUi'
    Initialize-TestGitRepo -Path $blobRedHome
    Initialize-TestGitRepo -Path $blobDxUi

    [void][IO.Directory]::CreateDirectory((Join-Path $blobDxUi 'docs'))
    [IO.File]::WriteAllText((Join-Path $blobDxUi 'docs/upgrade.md'), "# Upgrade`n")
    & git -C $blobDxUi add docs/upgrade.md
    & git -C $blobDxUi commit --quiet -m 'Add upgrade doc'
    $dxUiSha = (& git -C $blobDxUi rev-parse HEAD).Trim()

    [void][IO.Directory]::CreateDirectory((Join-Path $blobRedHome 'wiki'))
    [IO.File]::WriteAllText((Join-Path $blobRedHome 'wiki/Index.md'), "# Wiki`n- [Sample](Sample.md)`n")
    $validDoc = @"
# Sample
- [By main](https://github.com/RedSalamanders/DxUi/blob/main/docs/upgrade.md)
- [By sha](https://github.com/RedSalamanders/DxUi/blob/$dxUiSha/docs/upgrade.md#section)
"@
    [IO.File]::WriteAllText((Join-Path $blobRedHome 'wiki/Sample.md'), $validDoc)

    # Should pass with valid main and valid committed SHA.
    Test-FirstPartyGitHubBlobLinks -Root $blobRedHome

    # Broken ref must fail.
    $badRefSha = '0123456789abcdef0123456789abcdef01234567'
    [IO.File]::WriteAllText((Join-Path $blobRedHome 'wiki/Sample.md'), "# Sample`n- [Bad ref](https://github.com/RedSalamanders/DxUi/blob/$badRefSha/docs/upgrade.md)`n")
    $threwBadRef = $false
    try {
        Test-FirstPartyGitHubBlobLinks -Root $blobRedHome
    } catch {
        $threwBadRef = $_.Exception.Message -match 'broken first-party GitHub blob link'
    }
    Assert-True $threwBadRef 'Expected Test-FirstPartyGitHubBlobLinks to reject broken commit ref offline.'

    # Missing path at valid SHA must fail.
    [IO.File]::WriteAllText((Join-Path $blobRedHome 'wiki/Sample.md'), "# Sample`n- [Missing path](https://github.com/RedSalamanders/DxUi/blob/$dxUiSha/docs/missing.md)`n")
    $threwMissingPath = $false
    try {
        Test-FirstPartyGitHubBlobLinks -Root $blobRedHome
    } catch {
        $threwMissingPath = $_.Exception.Message -match 'broken first-party GitHub blob link'
    }
    Assert-True $threwMissingPath 'Expected Test-FirstPartyGitHubBlobLinks to reject missing target path offline.'

    Write-Host 'Validation.Tests.ps1 passed (4/4 cases).' -ForegroundColor Green
} finally {
    if (Test-Path -LiteralPath $fixtureRoot) {
        Remove-Item -LiteralPath $fixtureRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}
