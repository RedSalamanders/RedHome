<#
.SYNOPSIS
Tests Get-WorkspaceStatus and WorkspaceStatus.psm1 offline across all upstream freshness, ci-state, and -Live states.
#>
#Requires -Version 7.0
[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../..'))
Import-Module (Join-Path $repoRoot 'Tools/WorkspaceStatus.psm1') -Force

$fixturesParent = Join-Path $repoRoot '.build/test-fixtures'
[void][IO.Directory]::CreateDirectory($fixturesParent)
$fixtureRoot = Join-Path $fixturesParent ('workspace-status-' + [Guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($fixtureRoot)

function Assert-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) { throw "Assertion failed: $Message" }
}

function Invoke-Git {
    param([Parameter(Mandatory)][string]$Repo, [Parameter(Mandatory)][string[]]$Args)
    $out = & git -C $Repo @Args 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw "git $($Args -join ' ') failed in $Repo`: $($out -join "`n")"
    }
    return $out
}

function New-RepoWithRemote {
    param([Parameter(Mandatory)][string]$WorkDir, [Parameter(Mandatory)][string]$BareDir)

    [void][IO.Directory]::CreateDirectory($WorkDir)
    [void][IO.Directory]::CreateDirectory($BareDir)
    $null = Invoke-Git -Repo $BareDir -Args @('init', '--quiet', '--bare')
    $null = Invoke-Git -Repo $WorkDir -Args @('init', '--quiet', '--initial-branch=main')
    $null = Invoke-Git -Repo $WorkDir -Args @('config', 'user.name', 'Test User')
    $null = Invoke-Git -Repo $WorkDir -Args @('config', 'user.email', 'test@example.invalid')
    [IO.File]::WriteAllText((Join-Path $WorkDir 'README.md'), "base`n")
    $null = Invoke-Git -Repo $WorkDir -Args @('add', 'README.md')
    $null = Invoke-Git -Repo $WorkDir -Args @('commit', '--quiet', '-m', 'initial')
    $null = Invoke-Git -Repo $WorkDir -Args @('remote', 'add', 'origin', $BareDir)
    $null = Invoke-Git -Repo $WorkDir -Args @('push', '--quiet', '-u', 'origin', 'main')
}

function Add-Commit {
    param([Parameter(Mandatory)][string]$WorkDir, [Parameter(Mandatory)][string]$FileName, [Parameter(Mandatory)][string]$Message)
    [IO.File]::WriteAllText((Join-Path $WorkDir $FileName), "$Message`n")
    $null = Invoke-Git -Repo $WorkDir -Args @('add', $FileName)
    $null = Invoke-Git -Repo $WorkDir -Args @('commit', '--quiet', '-m', $Message)
}

try {
    $ws = Join-Path $fixtureRoot 'ws'
    $remotes = Join-Path $fixtureRoot 'remotes'
    [void][IO.Directory]::CreateDirectory($ws)
    [void][IO.Directory]::CreateDirectory($remotes)

    # 1. Synced (RedHome) + aged FETCH_HEAD
    $redHomeDir = Join-Path $ws 'RedHome'
    New-RepoWithRemote -WorkDir $redHomeDir -BareDir (Join-Path $remotes 'RedHome.git')
    $null = Invoke-Git -Repo $redHomeDir -Args @('fetch', '--quiet', 'origin')
    $fetchHeadPath = Join-Path $redHomeDir '.git/FETCH_HEAD'
    (Get-Item -LiteralPath $fetchHeadPath -Force).LastWriteTimeUtc = [DateTime]::UtcNow.AddDays(-3).AddHours(-1)

    # 2. Ahead (+2) (DxUi) + origin/ci-state snapshot + NoFetch (no FETCH_HEAD)
    $dxUiDir = Join-Path $ws 'DxUi'
    $dxUiBare = Join-Path $remotes 'DxUi.git'
    New-RepoWithRemote -WorkDir $dxUiDir -BareDir $dxUiBare
    $dxBaseSha = (Invoke-Git -Repo $dxUiDir -Args @('rev-parse', 'HEAD') | Select-Object -First 1).Trim()
    # Create ci-state on remote and fetch it via refspec without writing FETCH_HEAD? Actually git fetch writes FETCH_HEAD, so remove FETCH_HEAD afterward to test NoFetch.
    $null = Invoke-Git -Repo $dxUiDir -Args @('checkout', '--quiet', '--orphan', 'ci-state')
    $null = Invoke-Git -Repo $dxUiDir -Args @('rm', '-rf', '--quiet', '.')
    $dxState = '{"schemaVersion":1,"repository":"RedSalamanders/DxUi","commit":"' + $dxBaseSha + '","runId":"1001","outcome":"succeeded","finishedAt":"2026-12-04T12:00:00Z"}'
    [IO.File]::WriteAllText((Join-Path $dxUiDir 'state.json'), $dxState)
    $null = Invoke-Git -Repo $dxUiDir -Args @('add', 'state.json')
    $null = Invoke-Git -Repo $dxUiDir -Args @('commit', '--quiet', '-m', 'ci-state')
    $null = Invoke-Git -Repo $dxUiDir -Args @('push', '--quiet', 'origin', 'ci-state')
    $null = Invoke-Git -Repo $dxUiDir -Args @('checkout', '--quiet', 'main')
    $null = Invoke-Git -Repo $dxUiDir -Args @('branch', '-D', '--quiet', 'ci-state')
    $null = Invoke-Git -Repo $dxUiDir -Args @('fetch', '--quiet', 'origin')
    Remove-Item -LiteralPath (Join-Path $dxUiDir '.git/FETCH_HEAD') -Force
    Add-Commit -WorkDir $dxUiDir -FileName 'a1.txt' -Message 'ahead1'
    Add-Commit -WorkDir $dxUiDir -FileName 'a2.txt' -Message 'ahead2'

    # 3. Behind (-1) (RedSalamander) + origin/ci-state snapshot
    $rsDir = Join-Path $ws 'RedSalamander'
    $rsBare = Join-Path $remotes 'RedSalamander.git'
    New-RepoWithRemote -WorkDir $rsDir -BareDir $rsBare
    $rsBaseSha = (Invoke-Git -Repo $rsDir -Args @('rev-parse', 'HEAD') | Select-Object -First 1).Trim()
    Add-Commit -WorkDir $rsDir -FileName 'r1.txt' -Message 'remote1'
    $null = Invoke-Git -Repo $rsDir -Args @('push', '--quiet', 'origin', 'main')
    $rsRemoteSha = (Invoke-Git -Repo $rsDir -Args @('rev-parse', 'HEAD') | Select-Object -First 1).Trim()
    $null = Invoke-Git -Repo $rsDir -Args @('checkout', '--quiet', '--orphan', 'ci-state')
    $null = Invoke-Git -Repo $rsDir -Args @('rm', '-rf', '--quiet', '.')
    $rsState = '{"schemaVersion":1,"repository":"RedSalamanders/RedSalamander","commit":"' + $rsRemoteSha + '","runId":"2001","outcome":"failed","finishedAt":"2026-12-04T10:00:00Z"}'
    [IO.File]::WriteAllText((Join-Path $rsDir 'state.json'), $rsState)
    $null = Invoke-Git -Repo $rsDir -Args @('add', 'state.json')
    $null = Invoke-Git -Repo $rsDir -Args @('commit', '--quiet', '-m', 'ci-state')
    $null = Invoke-Git -Repo $rsDir -Args @('push', '--quiet', 'origin', 'ci-state')
    $null = Invoke-Git -Repo $rsDir -Args @('checkout', '--quiet', 'main')
    $null = Invoke-Git -Repo $rsDir -Args @('branch', '-D', '--quiet', 'ci-state')
    $null = Invoke-Git -Repo $rsDir -Args @('fetch', '--quiet', 'origin')
    $null = Invoke-Git -Repo $rsDir -Args @('reset', '--quiet', '--hard', $rsBaseSha)

    # 4. Diverged (+1/-1) (RedXe)
    $xeDir = Join-Path $ws 'RedXe'
    $xeBare = Join-Path $remotes 'RedXe.git'
    New-RepoWithRemote -WorkDir $xeDir -BareDir $xeBare
    $xeBaseSha = (Invoke-Git -Repo $xeDir -Args @('rev-parse', 'HEAD') | Select-Object -First 1).Trim()
    Add-Commit -WorkDir $xeDir -FileName 'xremote.txt' -Message 'remote-div'
    $null = Invoke-Git -Repo $xeDir -Args @('push', '--quiet', 'origin', 'main')
    $null = Invoke-Git -Repo $xeDir -Args @('fetch', '--quiet', 'origin')
    $null = Invoke-Git -Repo $xeDir -Args @('reset', '--quiet', '--hard', $xeBaseSha)
    Add-Commit -WorkDir $xeDir -FileName 'xlocal.txt' -Message 'local-div'

    # 5. NoUpstreamRef (RedPrism) — local git repo with no origin/main
    $prDir = Join-Path $ws 'RedPrism'
    [void][IO.Directory]::CreateDirectory($prDir)
    $null = Invoke-Git -Repo $prDir -Args @('init', '--quiet', '--initial-branch=main')
    $null = Invoke-Git -Repo $prDir -Args @('config', 'user.name', 'Test User')
    $null = Invoke-Git -Repo $prDir -Args @('config', 'user.email', 'test@example.invalid')
    [IO.File]::WriteAllText((Join-Path $prDir 'README.md'), "local only`n")
    $null = Invoke-Git -Repo $prDir -Args @('add', 'README.md')
    $null = Invoke-Git -Repo $prDir -Args @('commit', '--quiet', '-m', 'local')

    # Run offline status report
    $offlineReport = Get-WorkspaceStatusReport -WorkspaceRoot $ws -Hygiene
    $byRepo = @{}
    foreach ($r in $offlineReport.Repositories) { $byRepo[$r.Repository] = $r }

    Assert-True ($byRepo['RedHome'].Upstream -ceq 'Synced') "Expected Synced, got '$($byRepo['RedHome'].Upstream)'"
    Assert-True ($byRepo['RedHome'].FetchAge -ceq '3d ago') "Expected '3d ago', got '$($byRepo['RedHome'].FetchAge)'"
    Assert-True ($byRepo['DxUi'].Upstream -ceq 'Ahead (+2)') "Expected 'Ahead (+2)', got '$($byRepo['DxUi'].Upstream)'"
    Assert-True ($byRepo['DxUi'].FetchAge -ceq 'NoFetch') "Expected 'NoFetch', got '$($byRepo['DxUi'].FetchAge)'"
    Assert-True ($byRepo['DxUi'].CiState -like 'succeeded@1001*') "Expected DxUi CiState snapshot, got '$($byRepo['DxUi'].CiState)'"
    Assert-True ($byRepo['RedSalamander'].Upstream -ceq 'Behind (-1)') "Expected 'Behind (-1)', got '$($byRepo['RedSalamander'].Upstream)'"
    Assert-True ($byRepo['RedSalamander'].CiState -like 'failed@2001*') "Expected RS CiState snapshot, got '$($byRepo['RedSalamander'].CiState)'"
    Assert-True ($byRepo['RedXe'].Upstream -ceq 'Diverged (+1/-1)') "Expected 'Diverged (+1/-1)', got '$($byRepo['RedXe'].Upstream)'"
    Assert-True ($byRepo['RedPrism'].Upstream -ceq 'NoUpstreamRef') "Expected 'NoUpstreamRef', got '$($byRepo['RedPrism'].Upstream)'"

    # 7. Offline under -Live when remote/API fails
    $liveOffline = Get-WorkspaceStatusReport -WorkspaceRoot $ws -Live `
        -RemoteMainQuery { param($p, $g) return $null } `
        -HostedRunsQuery { param($p, $g) return $null }
    $liveOffMap = @{}
    foreach ($r in $liveOffline.Repositories) { $liveOffMap[$r.Repository] = $r }
    Assert-True ($liveOffMap['DxUi'].LiveVerdict -ceq 'Offline') "Expected Offline verdict, got '$($liveOffMap['DxUi'].LiveVerdict)'"
    Assert-True ($liveOffMap['RedSalamander'].LiveMain -ceq 'Offline') "Expected Offline LiveMain, got '$($liveOffMap['RedSalamander'].LiveMain)'"

    # 8. MatchesSnapshot vs RunFinishedAfterSnapshot under -Live, without mutating checkouts
    $dxHeadBefore = (Invoke-Git -Repo $dxUiDir -Args @('rev-parse', 'HEAD') | Select-Object -First 1).Trim()
    $rsHeadBefore = (Invoke-Git -Repo $rsDir -Args @('rev-parse', 'HEAD') | Select-Object -First 1).Trim()

    $liveMock = Get-WorkspaceStatusReport -WorkspaceRoot $ws -Live `
        -RemoteMainQuery {
            param($p, $g)
            $sha = (& git -C $p rev-parse refs/remotes/origin/main 2>$null).Trim()
            if ($sha) { return $sha }
            return (& git -C $p rev-parse HEAD 2>$null).Trim()
        } `
        -HostedRunsQuery {
            param($p, $g)
            if ($g -ceq 'RedSalamanders/DxUi') {
                return [pscustomobject]@{
                    workflow_runs = @(
                        [pscustomobject]@{ id = 1001; path = '.github/workflows/qualify.yml'; status = 'completed'; conclusion = 'success'; updated_at = '2026-12-04T12:00:00Z' }
                    )
                }
            } elseif ($g -ceq 'RedSalamanders/RedSalamander') {
                return [pscustomobject]@{
                    workflow_runs = @(
                        [pscustomobject]@{ id = 2005; path = '.github/workflows/qualify.yml'; status = 'completed'; conclusion = 'success'; updated_at = '2026-12-05T08:30:00Z' }
                    )
                }
            }
            return [pscustomobject]@{ workflow_runs = @() }
        }

    $liveMap = @{}
    foreach ($r in $liveMock.Repositories) { $liveMap[$r.Repository] = $r }
    Assert-True ($liveMap['DxUi'].LiveVerdict -ceq 'MatchesSnapshot') "Expected MatchesSnapshot, got '$($liveMap['DxUi'].LiveVerdict)'"
    Assert-True ($liveMap['RedSalamander'].LiveVerdict -ceq 'RunFinishedAfterSnapshot') "Expected RunFinishedAfterSnapshot, got '$($liveMap['RedSalamander'].LiveVerdict)'"
    Assert-True ($liveMap['RedSalamander'].CiState -like 'failed@2001*') 'CiState snapshot must stay distinct from newer live conclusion.'

    $dxHeadAfter = (Invoke-Git -Repo $dxUiDir -Args @('rev-parse', 'HEAD') | Select-Object -First 1).Trim()
    $rsHeadAfter = (Invoke-Git -Repo $rsDir -Args @('rev-parse', 'HEAD') | Select-Object -First 1).Trim()
    Assert-True ($dxHeadBefore -ceq $dxHeadAfter -and $rsHeadBefore -ceq $rsHeadAfter) 'Get-WorkspaceStatus must never switch, fetch, or rewrite checkouts.'

    # Verify CLI output preserves -Hygiene read-only inventory label and -AsObject with -Harness
    $hygieneOutput = (& pwsh -NoProfile -File (Join-Path $repoRoot 'Tools/Get-WorkspaceStatus.ps1') -Hygiene | Out-String)
    Assert-True ($LASTEXITCODE -eq 0) 'Get-WorkspaceStatus.ps1 -Hygiene failed.'
    Assert-True ($hygieneOutput -match 'read-only inventory; not a prune directive') 'Expected read-only inventory label in -Hygiene output.'

    $harnessObj = & (Join-Path $repoRoot 'Tools/Get-WorkspaceStatus.ps1') -Harness -AsObject
    Assert-True ($LASTEXITCODE -eq 0) 'Get-WorkspaceStatus.ps1 -Harness -AsObject failed.'
    Assert-True ($null -ne $harnessObj.Repositories -and $null -ne $harnessObj.Files -and $null -ne $harnessObj.Formatters -and $null -ne $harnessObj.Commands) `
        'Expected -Harness -AsObject to preserve Repositories, Files, Formatters, and Commands.'

    Write-Host 'Get-WorkspaceStatus.Tests.ps1 passed (8/8 scenarios + CLI checks).' -ForegroundColor Green
} finally {
    if (Test-Path -LiteralPath $fixtureRoot) {
        Remove-Item -LiteralPath $fixtureRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}
