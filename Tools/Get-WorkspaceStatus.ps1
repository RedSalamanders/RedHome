<#
.SYNOPSIS
Read-only health, upstream freshness, ci-state snapshot, and pin alignment report across all sibling RedSalamanders checkouts.
.DESCRIPTION
Inspects ../DxUi, ../RedSalamander, ../RedXe, ../RedPrism, ../RedTilde, ../RedMonitor, and
../RedSalamanders/.github relative to RedHome without modifying, switching, fetching, or rewriting any checkout.
Reports local HEAD freshness against origin/main (Synced, Ahead (+N), Behind (-N), Diverged (+A/-B), or NoUpstreamRef),
FETCH_HEAD age (or NoFetch), and the local origin/ci-state:state.json snapshot.
.PARAMETER Hygiene
Adds clone hygiene facts as a read-only inventory (not a prune directive), read from local git data only (no network access):
days since the last fetch (or NoFetch), local branches without an upstream, local branches already merged into
origin/main, local branches whose upstream was deleted on the remote, remote-tracking refs, and extra worktree registrations.
.PARAMETER Harness
Adds the harness report (convergence plan step CV-1-09), read from each clone's checked-out commit (HEAD), so
line-ending conversion and uncommitted edits never count as a difference:
- the SHA-256 of every file that must be the same in every repository, and how many different versions exist;
- where each format script takes clang-format from (the engine's Install-CiFormatter, a repository pin, a version
  written into the script, or whatever Visual Studio or PATH provides) and the version that source pins;
- every root PowerShell command with its declared parameters. Commands with the same letter take the same
  parameters.
Scripts are parsed, never run, and nothing is read from the network.
.PARAMETER Live
Runs read-only remote queries (`git ls-remote origin refs/heads/main` and `gh api` workflow runs) without switching,
fetching into, or rewriting any checkout. Compares hosted workflow conclusions against the local origin/ci-state:state.json
snapshot, distinguishing Offline, MatchesSnapshot, and RunFinishedAfterSnapshot.
.PARAMETER AsObject
Returns the rows as objects instead of formatted tables. With -Harness, returns one object whose Repositories,
Files, Formatters, and Commands properties hold the rows of each report.
#>
#Requires -Version 7.0
[CmdletBinding()]
param(
    [switch]$Hygiene,
    [switch]$Harness,
    [switch]$Live,
    [switch]$AsObject
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Import-Module (Join-Path $PSScriptRoot 'WorkspaceStatus.psm1') -Force

$redHomeRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
# From a linked worktree (such as .build/worktrees/<name>), the siblings sit beside the main checkout.
$redHomeCommonDir = ([string](& git -C $redHomeRoot rev-parse --path-format=absolute --git-common-dir 2>$null)).Trim()
$redHomeMain = if ($redHomeCommonDir) { Split-Path -Parent $redHomeCommonDir } else { $redHomeRoot }
$workspaceRoot = [IO.Path]::GetFullPath((Join-Path $redHomeMain '..'))

$report = Get-WorkspaceStatusReport -WorkspaceRoot $workspaceRoot -Hygiene:$Hygiene -Harness:$Harness -Live:$Live

if ($AsObject) {
    if ($Harness) {
        return [pscustomobject]@{
            Repositories = $report.Repositories
            Files        = $report.Harness.Files
            Formatters   = $report.Harness.Formatters
            Commands     = $report.Harness.Commands
        }
    }
    return $report.Repositories
}

$baseCols = @('Repository', 'Branch', 'Head', 'Upstream', 'FetchAge', 'Tree', 'CiEngine', 'DxUiLock', 'MonitorPin', 'CiState')
if ($Live) {
    $baseCols += @('LiveMain', 'LiveVerdict', 'LiveRun')
}
Write-Output (($report.Repositories | Format-Table $baseCols -AutoSize | Out-String -Width 4096).TrimEnd())

if ($Hygiene) {
    Write-Output ''
    Write-Output 'Clone hygiene (read-only inventory; not a prune directive):'
    Write-Output (($report.Repositories | Format-Table Repository, Fetched, LocalOnly, Merged, UpstreamGone, RemoteRefs, ExtraWorktrees -AutoSize | Out-String -Width 4096).TrimEnd())
}

if ($Harness) {
    $targets = $report.Harness.Targets
    $columns = @('File') + @($targets | ForEach-Object { $_.Short }) + @('Versions')
    Write-Output ''
    Write-Output 'Files that must be the same (SHA-256 at HEAD, first 8 hex digits; - means absent):'
    Write-Output (($report.Harness.ShortFiles | Format-Table $columns -AutoSize | Out-String -Width 4096).TrimEnd())
    Write-Output ''
    Write-Output 'Formatter each format script uses:'
    Write-Output (($report.Harness.Formatters | Format-Table Repository, Script, Source, Version -AutoSize | Out-String -Width 4096).TrimEnd())
    Write-Output ''
    Write-Output 'Root commands (the same letter means the same parameters; - means absent):'
    Write-Output (($report.Harness.CommandRows | Format-Table (@('Command') + @($targets | ForEach-Object { $_.Short }) + @('Sets')) -AutoSize | Out-String -Width 4096).TrimEnd())
    Write-Output (($report.Harness.SetRows | Format-Table Command, Set, Repositories, Parameters -AutoSize -Wrap | Out-String -Width 4096).TrimEnd())
}
