# RedSalamander (`../RedSalamander`)

- **Repository**: `RedSalamanders/RedSalamander` (`versionBase: 7.0`, Winget: `RedSalamanders.RedSalamander`, command aliases `RedSalamander` and `red`)
- **Authoritative sibling docs**: [AGENTS.md](../../RedSalamander/AGENTS.md), [Specs/README.md](../../RedSalamander/Specs/README.md), [README.md](../../RedSalamander/README.md), [Active WIP](../../RedSalamander/Specs/Plans/WIP/README.md)

## Overview & Architecture

Dual-pane DirectX/Direct2D/DirectWrite Windows file manager inspired by Open Salamander (~21 core native projects + ~90 localization satellite DLL projects):

- **`RedSalamander/`**: `FolderWindow` (dual-pane shell), `FolderView` (~10 `.cpp` units for DirectX list rendering, selection, drag-drop), Command Palette, Preferences dialog, modeless Find Files & Directories, and `SelfTest\` suites.
- **`Common/` & `Common/PlugInterfaces/`**: Shared helpers (`Core_SharedHelpers.md`), [JSON/JSON5 `SettingsStore`](https://github.com/RedSalamanders/RedSalamander/blob/main/Specs/Core/Core_Settings.md) under `%LOCALAPPDATA%\RedSalamander\Settings` (read/write through `yyjson`), `IconCache` (STA init on UI thread; MTA required on worker threads), token-registered cross-thread `PostMessagePayload` / `TakeMessagePayload`, and COM-style plugin interfaces (`RedSalamanderCreate`: `IFileSystem`, `IViewer`, `IHost`).
- **`Plugins/`**:
  - **VFS**: `FileSystem` (local/NTFS), `FileSystem7z`, `FileSystemCurl` (FTP/SFTP/SCP/IMAP), `FileSystemS3`, `FileSystemGoogleDrive`, `FileSystemMicrosoftDrive`, `FileSystemMtp` (MTA WPD workers, read-only default), `FileSystemDummy`.
  - **Terminal**: `Terminal` (embedded & floating sessions).
  - **Viewers**: `ViewerText`, `ViewerSqlite`, `ViewerSpace`, `ViewerImgRaw`, `ViewerVLC`, `ViewerPE`, `ViewerWeb` (WebView2).
- **Companion Executables**: `RedSalamanderSearchService` (SQLite + named-pipe indexing service), `RedConfigure`, `RedLauncher`.
- Both portable command aliases use the static-CRT launcher. It resolves the package executable and starts it with the package directory as its working directory. [WinGet contract](../../RedSalamander/Specs/Installer/WingetIntegration.md)
- The build and test maintainer owns adoption of the compatible DxUi API 6 pin and matching consumer qualification. [H5 receiving plan](https://github.com/RedSalamanders/RedSalamander/blob/main/Specs/Plans/WIP/DxUiApi6Adoption_2026-11-25.md)

## Repository-Specific Rules & Skills

- The [RedSalamander skill index](../../RedSalamander/AGENTS.md#skills-reference) owns the current package paths. The [skill catalog](Skill-Catalog.md#redsalamander) lists the product skills by task.
- **Tooling & Spec Governance**: Every file under `Tools/` must be classified in `Tools/tool-inventory.json` (`.\Tools\Get-ToolInventory.ps1 -Validate`). Spec reconciliation and immutable `Specs/Plans/Done/` protection (`Test-RSProtectedDoneHistory`) are checked by `.\Tools\Get-SpecInventory.ps1 -FailOnFindings`. Note: **never** read or touch `Specs/Plans/WIP/Notes_Scratch.md` unless explicitly instructed by name.
- **Fail-Closed Test Sandbox**: All test scratch/logs/evidence stay strictly inside the marked `RedSalamander.Perf` root on the fixed local drive the user selected (written `X:\RedSalamander.Perf` in that repository's `AGENTS.md`, where `X:` is a placeholder; never `.build`, never following links/junctions during cleanup, and purging any test-recycled items via `SelfTest::PurgeRecycledTestItems`).

## Key Commands

```powershell
Set-Location ..\RedSalamander
.\restore.ps1 -Platform x64
.\format.ps1 -Check
.\build.ps1 -Configuration Debug
.\test.ps1 -Explain
.\test.ps1
.\test.ps1 -Mode PrePush -Explain
.\validate.ps1
.\validate-specs.ps1
.\Verify-RedMonitorClient.ps1
.\Tools\Run-AllTests.ps1 -Suite Full -ValidationMode Fresh
```

`validate-specs.ps1` checks the product specification inventory. `build.ps1` accepts `-Clean`, `-Rebuild` and `-MaxCpuCount` for explicit native profiles. `build.ps1 -Analyze` writes an isolated diagnostic build under `.build/analysis`. [Build toolchain](https://github.com/RedSalamanders/RedSalamander/blob/main/Specs/Build/Build_Toolchain.md#diagnostic-code-analysis)

**Preferences > Advanced** opens the main settings file. RedMonitor owns its independent viewer profile. RedSalamander's next-start crash dialog handles the local report and the implicated-plugin recovery choice. [Settings contract](https://github.com/RedSalamanders/RedSalamander/blob/main/Specs/Core/Core_Settings.md) · [Crash handling](https://github.com/RedSalamanders/RedSalamander/blob/main/Specs/Core/Core_CrashHandling.md)

`test.ps1 -Full` runs one unattended native profile. `-Mode PrePush` runs the host profiles and cross-builds the other architecture. `Test-Changes.ps1` retains the single-profile compatibility arguments. For canonical evidence, explicit Resume and desktop admission, see the [run-evidence contract](https://github.com/RedSalamanders/RedSalamander/blob/17dfa92fecf09a52fcfb4627b5b8dcfcf9d3e089/Specs/Testing/Testing_RunEvidence.md). The root `package.ps1` command writes a clean-extraction checked Release ZIP to `.build/packages`. After both architecture ZIPs are available, `winget-manifest.ps1 -Version <package-version>` validates the generated manifests. The WinGet publication workflow checks installation and alias execution on native x64 and ARM64 before submission. [WinGet validation and publication](../../RedSalamander/Specs/Installer/WingetIntegration.md) The [Core performance contract](https://github.com/RedSalamanders/RedSalamander/blob/main/Specs/Core/Core_PerformanceAndResources.md) routes measured scenarios and budgets to their owners.

The hosted ARM64 fixture can close one exact WSL updater at desktop retirement after a contained test returns exit code 0 or 1. Its audit and the original foreground and focus result belong to the same native replay. Successful cleanup preserves the native exit status. Startup resamples an exact hidden WSL console within the existing observation deadline and requires a safe foreground. Eligible GitHub-hosted ARM64 test roles verify the installed WSL package or prepare the pinned signed Microsoft package, then record readiness. Prepared ARM64 Commands run live ViewerSpace hover first in ordinary and seeded unfiltered single-pass entries. The test verifies real pointer ownership and painted tooltips and records the observed windows on ownership loss. [Hosted build contract](https://github.com/RedSalamanders/RedSalamander/blob/main/Specs/Build/Build_UnifiedCI.md) · [Hosted desktop contract](https://github.com/RedSalamanders/RedSalamander/blob/main/Specs/Testing/Testing_SelfTests.md) · [Convergence evidence](../Specs/Plans/Done/Convergence_2026-11-17/DeferredTests.md#hosted-arm64-desktop-retirement-repair)

Return to [Index.md](Index.md).
