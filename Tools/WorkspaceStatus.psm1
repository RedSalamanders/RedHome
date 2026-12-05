# Read-only workspace freshness, pin alignment, ci-state snapshot, live GitHub check, and harness inventory.
#Requires -Version 7.0
Set-StrictMode -Version Latest

function Get-UpstreamFreshness {
    param([Parameter(Mandatory)][string]$Path)

    & git -C $Path rev-parse --verify --quiet refs/remotes/origin/main *> $null
    if ($LASTEXITCODE -ne 0) {
        return [ordered]@{
            Status = 'NoUpstreamRef'
            Ahead  = $null
            Behind = $null
        }
    }

    $counts = (& git -C $Path rev-list --left-right --count 'HEAD...refs/remotes/origin/main' 2>$null).Trim()
    if ($LASTEXITCODE -ne 0 -or -not $counts) {
        return [ordered]@{
            Status = 'NoUpstreamRef'
            Ahead  = $null
            Behind = $null
        }
    }

    $parts = @($counts -split '\s+')
    $ahead = [int]$parts[0]
    $behind = [int]$parts[1]
    $status = if ($ahead -eq 0 -and $behind -eq 0) {
        'Synced'
    } elseif ($ahead -gt 0 -and $behind -eq 0) {
        "Ahead (+$ahead)"
    } elseif ($ahead -eq 0 -and $behind -gt 0) {
        "Behind (-$behind)"
    } else {
        "Diverged (+$ahead/-$behind)"
    }

    return [ordered]@{
        Status = $status
        Ahead  = $ahead
        Behind = $behind
    }
}

function Get-FetchHeadAge {
    param([Parameter(Mandatory)][string]$Path)

    $commonDir = [string](& git -C $Path rev-parse --path-format=absolute --git-common-dir 2>$null)
    if (-not $commonDir.Trim()) { return 'NoFetch' }
    $fetchHead = Join-Path $commonDir.Trim() 'FETCH_HEAD'
    if (-not [IO.File]::Exists($fetchHead)) { return 'NoFetch' }

    $age = [DateTime]::UtcNow - (Get-Item -LiteralPath $fetchHead -Force).LastWriteTimeUtc
    return ('{0}d ago' -f [int][Math]::Max(0, [Math]::Floor($age.TotalDays)))
}

function Get-CiStateSnapshot {
    param([Parameter(Mandatory)][string]$Path)

    & git -C $Path rev-parse --verify --quiet refs/remotes/origin/ci-state *> $null
    if ($LASTEXITCODE -ne 0) { return $null }

    $raw = (& git -C $Path show 'origin/ci-state:state.json' 2>$null)
    if ($LASTEXITCODE -ne 0 -or -not $raw) { return $null }

    try {
        $data = ($raw -join "`n") | ConvertFrom-Json
        $commit = [string]$data.commit
        $shortCommit = if ($commit.Length -ge 8) { $commit.Substring(0, 8) } else { $commit }
        $outcome = [string]$data.outcome
        $runId = [string]$data.runId
        $finishedAt = [string]$data.finishedAt
        return [pscustomobject]@{
            Summary    = "$outcome@$runId ($shortCommit)"
            Outcome    = $outcome
            RunId      = $runId
            Commit     = $commit
            FinishedAt = $finishedAt
        }
    } catch {
        return $null
    }
}

function Get-CloneHygiene {
    param([Parameter(Mandatory)][string]$Path)

    $fetched = Get-FetchHeadAge -Path $Path

    $localOnly = 0
    $upstreamGone = 0
    $heads = @(& git -C $Path for-each-ref refs/heads '--format=%(refname:short)|%(upstream:short)|%(upstream:track)' 2>$null)
    foreach ($line in $heads) {
        $parts = @(([string]$line) -split '\|', 3)
        if ($parts.Count -lt 3 -or $parts[0] -ceq 'main') { continue }
        if (-not $parts[1]) { $localOnly++ }
        elseif ($parts[2] -match 'gone') { $upstreamGone++ }
    }

    $merged = '-'
    & git -C $Path rev-parse --verify --quiet refs/remotes/origin/main *> $null
    if ($LASTEXITCODE -eq 0) {
        $merged = @(& git -C $Path branch --merged origin/main '--format=%(refname:short)' 2>$null |
            Where-Object { $_ -and $_ -cne 'main' -and $_ -notmatch '^\(' }).Count
    }

    $remoteRefs = @(& git -C $Path for-each-ref refs/remotes/origin '--format=%(refname:short)' 2>$null |
        Where-Object { $_ -and $_ -cne 'origin/HEAD' -and $_ -cne 'origin' }).Count
    $worktrees = @(& git -C $Path worktree list --porcelain 2>$null | Where-Object { $_ -like 'worktree *' }).Count
    $extraWorktrees = [Math]::Max(0, $worktrees - 1)

    return [ordered]@{
        Fetched        = $fetched
        LocalOnly      = $localOnly
        Merged         = $merged
        UpstreamGone   = $upstreamGone
        RemoteRefs     = $remoteRefs
        ExtraWorktrees = $extraWorktrees
    }
}

function Get-LiveRepoStatus {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$GitHubRepo,
        [AllowNull()][object]$CiSnapshot,
        [Parameter(Mandatory)][bool]$HasCiManifest,
        [AllowNull()][scriptblock]$RemoteMainQuery,
        [AllowNull()][scriptblock]$HostedRunsQuery
    )

    $remoteSha = $null
    try {
        if ($null -ne $RemoteMainQuery) {
            $remoteSha = & $RemoteMainQuery $Path $GitHubRepo
        } else {
            $lsLine = (& git -C $Path ls-remote origin refs/heads/main 2>$null | Select-Object -First 1)
            if ($LASTEXITCODE -eq 0 -and $lsLine) {
                $remoteSha = ([string]$lsLine -split '\s+')[0].Trim()
            }
        }
    } catch {
        $remoteSha = $null
    }

    $runsPayload = $null
    try {
        if ($null -ne $HostedRunsQuery) {
            $runsPayload = & $HostedRunsQuery $Path $GitHubRepo
        } else {
            $json = & gh api "repos/$GitHubRepo/actions/runs?branch=main&per_page=10" 2>$null
            if ($LASTEXITCODE -eq 0 -and $json) {
                $runsPayload = ($json -join "`n") | ConvertFrom-Json
            }
        }
    } catch {
        $runsPayload = $null
    }

    if (-not $remoteSha -or $null -eq $runsPayload) {
        return [ordered]@{
            LiveMain    = 'Offline'
            LiveVerdict = 'Offline'
            LiveRun     = 'Offline'
        }
    }

    $localOriginSha = ''
    & git -C $Path rev-parse --verify --quiet refs/remotes/origin/main *> $null
    if ($LASTEXITCODE -eq 0) {
        $localOriginSha = (& git -C $Path rev-parse refs/remotes/origin/main 2>$null).Trim()
    }
    $shortRemote = if ($remoteSha.Length -ge 8) { $remoteSha.Substring(0, 8) } else { $remoteSha }
    $liveMain = if ($localOriginSha -and $localOriginSha -ceq $remoteSha) { "$shortRemote=origin" } elseif ($localOriginSha) { "$shortRemote!=origin" } else { $shortRemote }

    $runs = @($runsPayload.workflow_runs)
    $qualifyRuns = @($runs | Where-Object { $_.PSObject.Properties['path'] -and [string]$_.path -ceq '.github/workflows/qualify.yml' })
    $candidateRuns = if ($HasCiManifest -and $qualifyRuns.Count -gt 0) { $qualifyRuns } else { $runs }
    $completed = @($candidateRuns | Where-Object { [string]$_.status -ceq 'completed' } | Select-Object -First 1)
    $active = @($candidateRuns | Where-Object { [string]$_.status -cne 'completed' } | Select-Object -First 1)

    $liveRun = if ($completed.Count -gt 0) {
        $c = $completed[0]
        $summary = "$($c.id) ($($c.conclusion))"
        if ($active.Count -gt 0) { $summary += "; active $($active[0].id)" }
        $summary
    } elseif ($active.Count -gt 0) {
        "active $($active[0].id) ($($active[0].status))"
    } else {
        'none'
    }

    if ($null -eq $CiSnapshot) {
        $verdict = if ($HasCiManifest) {
            if ($completed.Count -gt 0) { 'RunFinishedAfterSnapshot' } else { 'NoSnapshot' }
        } elseif ($completed.Count -gt 0) {
            "$($completed[0].conclusion)@$($completed[0].id)"
        } else {
            'NoRuns'
        }
        return [ordered]@{
            LiveMain    = $liveMain
            LiveVerdict = $verdict
            LiveRun     = $liveRun
        }
    }

    $verdict = 'MatchesSnapshot'
    if ($completed.Count -gt 0) {
        $latest = $completed[0]
        $latestId = [string]$latest.id
        if ($latestId -cne [string]$CiSnapshot.RunId) {
            $newerByTime = $false
            if ($CiSnapshot.FinishedAt -and $latest.PSObject.Properties['updated_at'] -and $latest.updated_at) {
                try {
                    $tRun = [DateTimeOffset]::Parse([string]$latest.updated_at)
                    $tSnap = [DateTimeOffset]::Parse([string]$CiSnapshot.FinishedAt)
                    $newerByTime = $tRun -gt $tSnap
                } catch {
                    $newerByTime = $false
                }
            }
            $newerById = $false
            try { $newerById = ([int64]$latestId -gt [int64]$CiSnapshot.RunId) } catch { $newerById = $false }
            if ($newerByTime -or $newerById) {
                $verdict = 'RunFinishedAfterSnapshot'
            }
        }
    }

    return [ordered]@{
        LiveMain    = $liveMain
        LiveVerdict = $verdict
        LiveRun     = $liveRun
    }
}

function Read-ByteLine {
    param([Parameter(Mandatory)][IO.Stream]$Stream)

    $line = [IO.MemoryStream]::new()
    while ($true) {
        $value = $Stream.ReadByte()
        if ($value -lt 0) { throw 'git cat-file stopped answering.' }
        if ($value -eq 10) { break }
        $line.WriteByte([byte]$value)
    }
    return [Text.Encoding]::UTF8.GetString($line.ToArray())
}

function Read-HeadBlobs {
    param([Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][AllowEmptyCollection()][string[]]$RelativePaths)

    $blobs = @{}
    $wanted = @($RelativePaths | Where-Object { $_ } | Sort-Object -Unique)
    if (-not $wanted.Count) { return $blobs }

    $info = [Diagnostics.ProcessStartInfo]::new('git')
    foreach ($argument in @('-C', $Path, 'cat-file', '--batch')) { $info.ArgumentList.Add($argument) }
    $info.UseShellExecute = $false
    $info.RedirectStandardInput = $true
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    $info.StandardInputEncoding = [Text.UTF8Encoding]::new($false)
    $process = [Diagnostics.Process]::Start($info)
    try {
        $stderr = $process.StandardError.ReadToEndAsync()
        $output = $process.StandardOutput.BaseStream
        foreach ($relative in $wanted) {
            $process.StandardInput.Write("HEAD:$relative`n")
            $process.StandardInput.Flush()
            $header = [regex]::Match((Read-ByteLine -Stream $output), '^[0-9a-f]+ (\w+) (\d+)$')
            if (-not $header.Success) { continue }
            $bytes = [byte[]]::new([int]$header.Groups[2].Value)
            $offset = 0
            while ($offset -lt $bytes.Length) {
                $read = $output.Read($bytes, $offset, $bytes.Length - $offset)
                if ($read -le 0) { throw "git cat-file stopped answering in $Path." }
                $offset += $read
            }
            $null = $output.ReadByte()
            if ($header.Groups[1].Value -ceq 'blob') { $blobs[$relative] = $bytes }
        }
        $process.StandardInput.Close()
        $process.WaitForExit()
        $null = $stderr.Result
    } finally {
        $process.Dispose()
    }
    return $blobs
}

function ConvertTo-Text {
    param([AllowNull()][byte[]]$Bytes)

    if ($null -eq $Bytes) { return $null }
    return [Text.Encoding]::UTF8.GetString($Bytes).TrimStart([char]0xFEFF)
}

function Get-Sha256Hex {
    param([Parameter(Mandatory)][AllowEmptyCollection()][byte[]]$Bytes)

    $sha = [Security.Cryptography.SHA256]::Create()
    try { return -join ($sha.ComputeHash($Bytes) | ForEach-Object { $_.ToString('x2') }) }
    finally { $sha.Dispose() }
}

function Get-FormatterSource {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][AllowEmptyCollection()][string[]]$RootFiles,
        [Parameter(Mandatory)][hashtable]$Blobs
    )

    $script = @('format.ps1', 'format-all.ps1') | Where-Object { $RootFiles -contains $_ } | Select-Object -First 1
    if (-not $script) { return [ordered]@{ Script = '-'; Source = '-'; Version = '-' } }

    $text = [string](ConvertTo-Text $Blobs[$script])
    $modules = @([regex]::Matches($text, '[''"]([^''"\r\n]+\.psm1)[''"]') |
        ForEach-Object { $_.Groups[1].Value -replace '\\', '/' })
    $moduleBlobs = Read-HeadBlobs -Path $Path -RelativePaths $modules
    foreach ($module in $moduleBlobs.Keys) { $text += "`n" + (ConvertTo-Text $moduleBlobs[$module]) }

    if ($text -match 'Install-CiFormatter') {
        $policy = Join-Path $Path '.ci-engine/Policy/clang-format.json'
        $version = if (Test-Path -LiteralPath $policy -PathType Leaf) {
            [string](Get-Content -LiteralPath $policy -Raw | ConvertFrom-Json).version
        } else { 'no .ci-engine' }
        return [ordered]@{ Script = $script; Source = 'Engine'; Version = $version }
    }
    $pin = ConvertTo-Text $Blobs['Build/clang-format.json']
    if ($pin -and $text -match 'clang-format\.json') {
        return [ordered]@{ Script = $script; Source = 'Repository pin'; Version = [string]($pin | ConvertFrom-Json).version }
    }
    $literal = [regex]::Match($text, 'clang-format[^\r\n]{0,40}?\b(\d+\.\d+\.\d+)\b')
    if ($literal.Success) {
        return [ordered]@{ Script = $script; Source = 'Written in script'; Version = $literal.Groups[1].Value }
    }
    return [ordered]@{ Script = $script; Source = 'Visual Studio or PATH'; Version = 'unpinned' }
}

function Get-RootCommand {
    param([Parameter(Mandatory)][AllowEmptyCollection()][string[]]$RootFiles, [Parameter(Mandatory)][hashtable]$Blobs)

    foreach ($file in $RootFiles | Where-Object { $_ -like '*.ps1' } | Sort-Object) {
        $text = [string](ConvertTo-Text $Blobs[$file])
        $tokens = $null
        $parseErrors = $null
        $ast = [Management.Automation.Language.Parser]::ParseInput($text, [ref]$tokens, [ref]$parseErrors)
        $names = @()
        if ($ast.ParamBlock) {
            $names = @($ast.ParamBlock.Parameters | ForEach-Object { '-' + $_.Name.VariablePath.UserPath } | Sort-Object)
        }
        $parameters = if ($names.Count) { $names -join ' ' } else { '(none)' }
        if ($parseErrors.Count) { $parameters += ' (does not parse)' }
        [pscustomobject]@{ Command = $file; Parameters = $parameters }
    }
}

function Get-WorkspaceStatusReport {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$WorkspaceRoot,
        [switch]$Hygiene,
        [switch]$Harness,
        [switch]$Live,
        [AllowNull()][scriptblock]$RemoteMainQuery = $null,
        [AllowNull()][scriptblock]$HostedRunsQuery = $null
    )

    $dxUiRoot = Join-Path $WorkspaceRoot 'DxUi'
    $dxUiHead = if (Test-Path -LiteralPath (Join-Path $dxUiRoot '.git')) {
        (& git -C $dxUiRoot rev-parse HEAD 2>$null).Trim()
    } else { '' }

    $absentHygiene = [ordered]@{
        Fetched = '-'; LocalOnly = '-'; Merged = '-'; UpstreamGone = '-'; RemoteRefs = '-'; ExtraWorktrees = '-'
    }

    $targets = @(
        @{ Name = 'RedHome'; Rel = 'RedHome'; Short = 'Home'; GitHub = 'RedSalamanders/RedHome'; NativeCi = $false },
        @{ Name = 'DxUi'; Rel = 'DxUi'; Short = 'Dx'; GitHub = 'RedSalamanders/DxUi'; NativeCi = $true },
        @{ Name = 'RedSalamander'; Rel = 'RedSalamander'; Short = 'RS'; GitHub = 'RedSalamanders/RedSalamander'; NativeCi = $true },
        @{ Name = 'RedXe'; Rel = 'RedXe'; Short = 'Xe'; GitHub = 'RedSalamanders/RedXe'; NativeCi = $true },
        @{ Name = 'RedPrism'; Rel = 'RedPrism'; Short = 'Pr'; GitHub = 'RedSalamanders/RedPrism'; NativeCi = $true },
        @{ Name = 'RedTilde'; Rel = 'RedTilde'; Short = 'Ti'; GitHub = 'RedSalamanders/RedTilde'; NativeCi = $true },
        @{ Name = 'RedMonitor'; Rel = 'RedMonitor'; Short = 'Mo'; GitHub = 'RedSalamanders/RedMonitor'; NativeCi = $true },
        @{ Name = 'RedSalamanders/.github'; Rel = 'RedSalamanders/.github'; Short = 'Engine'; GitHub = 'RedSalamanders/.github'; NativeCi = $false }
    )

    $harnessFiles = @(
        '.clang-format',
        '.editorconfig',
        '.gitattributes',
        'Build/NativeBuildPolicy.targets',
        'Build/PinnedDxUiPolicy.targets',
        'CLAUDE.md',
        '.claude/settings.json',
        '.github/copilot-instructions.md',
        '.github/dependabot.yml'
    )

    $rows = @(foreach ($t in $targets) {
        $path = Join-Path $WorkspaceRoot $t.Rel
        if (-not (Test-Path -LiteralPath (Join-Path $path '.git'))) {
            $absent = [ordered]@{
                Repository = $t.Name
                Branch     = '<absent>'
                Head       = '-'
                Upstream   = '-'
                FetchAge   = '-'
                Tree       = '-'
                CiEngine   = '-'
                DxUiLock   = '-'
                MonitorPin = '-'
                CiState    = '-'
            }
            if ($Live) {
                $absent['LiveMain'] = '-'
                $absent['LiveVerdict'] = '-'
                $absent['LiveRun'] = '-'
            }
            if ($Hygiene) { foreach ($key in $absentHygiene.Keys) { $absent[$key] = $absentHygiene[$key] } }
            [pscustomobject]$absent
            continue
        }

        $branch = (& git -C $path rev-parse --abbrev-ref HEAD 2>$null).Trim()
        $head = (& git -C $path rev-parse HEAD 2>$null).Trim()
        $dirty = [bool](& git -C $path status --porcelain --untracked-files=normal 2>$null)
        $freshness = Get-UpstreamFreshness -Path $path
        $fetchAge = Get-FetchHeadAge -Path $path
        $ciSnapshot = if ($t.NativeCi) { Get-CiStateSnapshot -Path $path } else { $null }
        $ciStateSummary = if (-not $t.NativeCi) { '-' } elseif ($null -ne $ciSnapshot) { $ciSnapshot.Summary } else { 'NoSnapshot' }

        $ciStatus = '-'
        $ciProjectPath = Join-Path $path '.ci/project.json'
        if (Test-Path -LiteralPath $ciProjectPath -PathType Leaf) {
            $proj = Get-Content -LiteralPath $ciProjectPath -Raw | ConvertFrom-Json
            $pin = [string]$proj.engine.ref
            $engineDir = Join-Path $path '.ci-engine'
            if (-not (Test-Path -LiteralPath (Join-Path $engineDir '.git'))) {
                $ciStatus = "MISSING (pin $($pin.Substring(0, 8)))"
            } else {
                $eHead = (& git -C $engineDir rev-parse HEAD 2>$null).Trim()
                $eDirty = [bool](& git -C $engineDir status --porcelain --untracked-files=all 2>$null)
                if ($eDirty) { $ciStatus = "DIRTY ($($eHead.Substring(0, 8)))" }
                elseif ($eHead -cne $pin) { $ciStatus = "MISMATCH ($($eHead.Substring(0, 8)) != $($pin.Substring(0, 8)))" }
                else { $ciStatus = "OK ($($pin.Substring(0, 8)))" }
            }
        }

        $dxUiStatus = '-'
        $dxUiLockPath = Join-Path $path 'Dependencies/DxUi.lock.json'
        if (Test-Path -LiteralPath $dxUiLockPath -PathType Leaf) {
            $lock = Get-Content -LiteralPath $dxUiLockPath -Raw | ConvertFrom-Json
            $shortLock = ([string]$lock.commit).Substring(0, 8)
            $atMain = if ($dxUiHead -and $dxUiHead -ceq [string]$lock.commit) { '=main' } else { '' }
            $dxUiStatus = "API$($lock.apiRevision)@$shortLock$atMain"
        } elseif ($t.Name -ceq 'DxUi') {
            $capPath = Join-Path $path 'capabilities.json'
            if (Test-Path -LiteralPath $capPath -PathType Leaf) {
                $cap = Get-Content -LiteralPath $capPath -Raw | ConvertFrom-Json
                $dxUiStatus = "Producer(API$($cap.apiRevision))"
            }
        }

        $rmStatus = '-'
        $rmLockPath = Join-Path $path 'Dependencies/RedMonitor.lock.json'
        if (Test-Path -LiteralPath $rmLockPath -PathType Leaf) {
            $rm = Get-Content -LiteralPath $rmLockPath -Raw | ConvertFrom-Json
            $rmStatus = "API$($rm.apiRevision)@$(([string]$rm.commit).Substring(0, 8))"
        } elseif ($t.Name -ceq 'RedMonitor') {
            $rmStatus = 'Producer(API1)'
        }

        $row = [ordered]@{
            Repository = $t.Name
            Branch     = $branch
            Head       = if ($head.Length -ge 8) { $head.Substring(0, 8) } else { $head }
            Upstream   = $freshness.Status
            FetchAge   = $fetchAge
            Tree       = if ($dirty) { 'Dirty' } else { 'Clean' }
            CiEngine   = $ciStatus
            DxUiLock   = $dxUiStatus
            MonitorPin = $rmStatus
            CiState    = $ciStateSummary
        }
        if ($Live) {
            $liveInfo = Get-LiveRepoStatus -Path $path -GitHubRepo $t.GitHub -CiSnapshot $ciSnapshot `
                -HasCiManifest:$t.NativeCi -RemoteMainQuery $RemoteMainQuery -HostedRunsQuery $HostedRunsQuery
            $row['LiveMain'] = $liveInfo.LiveMain
            $row['LiveVerdict'] = $liveInfo.LiveVerdict
            $row['LiveRun'] = $liveInfo.LiveRun
        }
        if ($Hygiene) {
            $facts = Get-CloneHygiene -Path $path
            foreach ($key in $facts.Keys) { $row[$key] = $facts[$key] }
        }
        [pscustomobject]$row
    })

    $harnessData = $null
    if ($Harness) {
        $present = @($targets | Where-Object { Test-Path -LiteralPath (Join-Path (Join-Path $WorkspaceRoot $_.Rel) '.git') })
        $hashes = @{}
        $formatters = [Collections.Generic.List[object]]::new()
        $commands = [Collections.Generic.List[object]]::new()
        foreach ($t in $present) {
            $path = Join-Path $WorkspaceRoot $t.Rel
            $rootFiles = @(& git -C $path ls-tree --name-only HEAD 2>$null)
            $wanted = @($harnessFiles) + @($rootFiles | Where-Object { $_ -like '*.ps1' }) +
                @('Build/clang-format.json', 'Policy/clang-format.json')
            $blobs = Read-HeadBlobs -Path $path -RelativePaths $wanted
            $repoHashes = @{}
            foreach ($file in $harnessFiles) {
                if ($blobs.ContainsKey($file)) { $repoHashes[$file] = Get-Sha256Hex -Bytes $blobs[$file] }
            }
            $hashes[$t.Short] = $repoHashes

            $formatter = if ($t.Short -ceq 'Engine') {
                $policy = ConvertTo-Text $blobs['Policy/clang-format.json']
                if ($policy) {
                    [ordered]@{ Script = 'Policy/clang-format.json'; Source = 'CI pin'; Version = [string]($policy | ConvertFrom-Json).version }
                } else { [ordered]@{ Script = '-'; Source = '-'; Version = '-' } }
            } else { Get-FormatterSource -Path $path -RootFiles $rootFiles -Blobs $blobs }
            $formatters.Add([pscustomobject]@{
                    Repository = $t.Name
                    Script     = $formatter.Script
                    Source     = $formatter.Source
                    Version    = $formatter.Version
                })

            foreach ($command in Get-RootCommand -RootFiles $rootFiles -Blobs $blobs) {
                $commands.Add([pscustomobject]@{ Repository = $t.Name; Short = $t.Short; Command = $command.Command; Parameters = $command.Parameters })
            }
        }

        $fileRows = @(foreach ($file in $harnessFiles) {
            $full = [ordered]@{ File = $file }
            $short = [ordered]@{ File = $file }
            $seen = [Collections.Generic.HashSet[string]]::new()
            foreach ($t in $targets) {
                $hash = if ($hashes.ContainsKey($t.Short)) { $hashes[$t.Short][$file] } else { $null }
                $full[$t.Short] = if ($hash) { $hash } else { '-' }
                $short[$t.Short] = if ($hash) { $hash.Substring(0, 8) } else { '-' }
                if ($hash) { $null = $seen.Add($hash) }
            }
            $full['Versions'] = $seen.Count
            $short['Versions'] = $seen.Count
            [pscustomobject]@{ Full = [pscustomobject]$full; Short = [pscustomobject]$short }
        })

        $commandRows = [Collections.Generic.List[object]]::new()
        $setRows = [Collections.Generic.List[object]]::new()
        foreach ($group in $commands | Group-Object Command | Sort-Object Name) {
            $letters = [ordered]@{}
            foreach ($entry in $group.Group) {
                if (-not $letters.Contains($entry.Parameters)) { $letters[$entry.Parameters] = [string][char](65 + $letters.Count) }
            }
            $row = [ordered]@{ Command = $group.Name }
            foreach ($t in $targets) {
                $entry = $group.Group | Where-Object { $_.Short -ceq $t.Short } | Select-Object -First 1
                $row[$t.Short] = if ($entry) { $letters[$entry.Parameters] } else { '-' }
            }
            $row['Sets'] = $letters.Count
            $commandRows.Add([pscustomobject]$row)
            foreach ($parameters in $letters.Keys) {
                $setRows.Add([pscustomobject]@{
                        Command      = $group.Name
                        Set          = $letters[$parameters]
                        Repositories = (@($group.Group | Where-Object { $_.Parameters -eq $parameters } | ForEach-Object Short) -join ' ')
                        Parameters   = $parameters
                    })
            }
        }

        $harnessData = [pscustomobject]@{
            Targets     = $targets
            Files       = @($fileRows | ForEach-Object Full)
            ShortFiles  = @($fileRows | ForEach-Object Short)
            Formatters  = $formatters.ToArray()
            Commands    = $commands.ToArray()
            CommandRows = $commandRows.ToArray()
            SetRows     = $setRows.ToArray()
        }
    }

    return [pscustomobject]@{
        Repositories = $rows
        Harness      = $harnessData
    }
}

Export-ModuleMember -Function Get-WorkspaceStatusReport
