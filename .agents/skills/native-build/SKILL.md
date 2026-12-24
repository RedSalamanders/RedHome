---
name: native-build
description: Build, restore, and package RedSalamanders C++ repositories through their root entry points - the six-profile matrix, pinned dependencies under .build, Visual Studio discovery, a running-executable preflight that never kills, ARM64 cross-builds, a real ASan probe, and Release-only packages with a clean-extraction smoke. Use when building, restoring, or packaging, or when diagnosing a compiler, linker, toolchain, or dependency failure.
---

# Build, Restore, And Package

Read the target repository's build contract and the validation section of the owning domain spec before choosing the final build matrix. Each repository's commands are in [references/repository-facts.md](references/repository-facts.md); where they still differ, the `Differences To Converge` table names the register rows (E-01 to E-12) that make them one table. This skill applies in every repository; the repository's `AGENTS.md` and `Specs/` win on any conflict. Compiler switches and warnings are in [modern-cpp-windows](../modern-cpp-windows/SKILL.md), producer pins in [cross-repo-pins](../cross-repo-pins/SKILL.md), and what a test run proves in [test-evidence](../test-evidence/SKILL.md).

## Entry Points

- Use the repository's root entry points (`build.ps1`, `test.ps1`, `package.ps1`, and the restore scripts) instead of assembling ad hoc MSBuild commands. Select the platform and the configuration explicitly.
- `build.ps1` discovers Visual Studio, including prerelease instances. Never hardcode a developer's installation path or toolset in project files or scripts.
- Change shared toolchain, output-path, versioning, and compile defaults in `Directory.Build.props` and `Directory.Build.targets` (and the family-level props files), not by copying edits across individual `.vcxproj` files.
- Before changing a build script or helper, follow the repository's tooling rules (its facts name them).

## Profiles

- Six profiles: x64 and ARM64, each in Debug, Release, and ASan Debug.
- Build Debug, Release, and ASan Debug when changing project properties, manifests, or compiler behavior. Build x64 and ARM64 when changing vcpkg, platform mapping, or dependency paths.
- **ARM64 is a cross-build.** On an x64 host the ARM64 build runs no ARM64 test, and a cross-build success does not establish native runtime support. ARM64 runtime tests require a native ARM64 host.
- **ASan Debug is real.** Run its tests natively; the deliberate isolated probe must produce an AddressSanitizer diagnostic.
- Build with `/Wall` and `/WX` disabled. Build acceptance requires zero warnings and errors across all six profiles.

RedSalamander keeps its portable `RedLauncher.exe` on the static CRT. Verify the executable's imports and launch from a clean package on x64 and native ARM64. [WinGet integration](../../../../RedSalamander/Specs/Installer/WingetIntegration.md)

## Outputs And Dependencies

- Outputs are always `.build/<Platform>/<Configuration>/`, intermediates are under `.build/Intermediate/`, and every generated file stays beneath the repository's `.build/`.
- The pinned vcpkg checkout and all package state stay beneath `.build/`. Never substitute a developer-global install, and never use `vcpkg integrate install`; the repository supplies its manifest and toolchain integration explicitly. The tool commit is pinned (`vcpkg-tool.json`); keep the pin files intentional and reviewed.
- vcpkg builds with the Visual Studio installation and default MSVC toolset that the build's MSBuild uses, never the newest toolset it finds, through pinned triplets under the output root. Never hard-code an installation or toolset, or set `VCPKG_OVERLAY_TRIPLETS`, to get around a restore.
- Consume `DxUi` and `RedMonitor` only through their pins: never compile a sibling checkout, borrow its outputs, add an unpinned sibling checkout to the build, or repair a pin mismatch by resetting it. A build may report that a producer's `main` is newer than the lock; it never changes the pin.
- Each build captures its log; read it for the first compiler error when the terminal truncates a diagnostic. Keep build logs and test receipts separate, and verify the profile matrix, the dependency closure, and the receipts separately.

## Running Executables

Every build, clean, and rebuild preflights the outputs the selected profile replaces. A running process whose normalized path exactly matches one of them blocks the build with its process ID, path, and command line, and is never terminated; same-name processes from another checkout or profile are ignored. Automatic cleanup is limited to descendants launched and contained by the current operation.

## Packaging

- Packaging is a separate Release operation, never a default build step, and it never packages Debug. Package only after validation.
- Package only a Production-Only Release build (`ENABLE_TESTS` disabled) containing zero unapproved test code, harnesses, fixtures, or test-only `friend` declarations; run Release behavioral and performance suites on a separate `Release` + `ENABLE_TESTS` build. Any entry point kept outside `ENABLE_TESTS` in Production Release must be explicitly documented in the owning build/validation spec with zero steady-state memory and CPU impact ([Shared-Engineering-Policies.md](../../../wiki/Shared-Engineering-Policies.md#8-production-release-vs-enable_tests-separation-zero-overhead-exceptions-only)).
- The package is staged under `.build/` and never committed, with the app-local Visual C++ runtime, the dependency DLLs the import table names, and their notices.
- Each documented public command-line entry point and every advertised alias accepts `--help` in Release. Print usage to stdout and exit with code 0 before opening a window or initializing settings, recovery, or other application state.
- In a clean extraction with a system-only `Path`, verify nonempty help on stdout and exit code 0 for each packaged public command. Run the product's hidden production smoke, using WARP where required. Before WinGet submission, verify the same help behavior through each installed alias on every declared native architecture.

## Diagnosing A Failure

1. For a dependency failure, run the restore for the exact platform and fix the first vcpkg diagnostic (the first configure log under `vcpkg_buildtrees`).
2. Re-run `build.ps1` with the exact configuration and platform that failed.
3. Fix every project-code diagnostic; read the captured log when the terminal truncates it.
4. After a successful build, iterate with `Test-Changes.ps1 -Explain` and the affected suites. A focused repair run is partial evidence and does not close the final obligations. Full and PrePush are explicit: use the owning scoped-testing contract to account for matching CI obligations and exact local evidence instead of repeating unchanged identical tests. Pending CI or foreground or platform acceptance is not a repository pass.
5. Before closeout, confirm that the authoritative domain spec matches the validated behavior, and move a finished WIP plan to `Specs/Plans/Done/` only after merging its lasting requirements into that spec ([spec-workflow](../spec-workflow/SKILL.md)).

## Repository Facts

The command table, parameters, outputs, packaging, and product build rules of every repository: [references/repository-facts.md](references/repository-facts.md).

## Differences To Converge

| Topic | Today (per repository) | Common target |
| --- | --- | --- |
| `build.ps1` parameters (register E-05) | Common `-Configuration`, `-Platform`, `-Clean`, `-Rebuild`, `-MaxCpuCount` across products; run `Get-Help ./build.ps1` in the owning repository for current mutable switches and defaults. | Route mutable parameter details to `Get-Help ./build.ps1` and the owning build contract. |
| Packaging (register E-06) | All five applications publish `package.ps1` with `.build/packages` as the canonical location. RedSalamander and RedTilde retain legacy package discovery. | Record RedSalamander's native clean-package and installed-alias evidence. |
| Restore entry points (registers E-07, E-09, E-12) | All six repositories publish `restore.ps1` and default `vcpkg-install.ps1` to x64. RedSalamander retains `Tools/Restore-DxUi.ps1` for its pinned consumer restore. | Verify RedSalamander's clean x64 and ARM64 restores and bring the DxUi consumer tooling forward through its API 6 plan. |
| Test entry point (register E-03) | All six repositories publish root `test.ps1`. RedSalamander routes it through its canonical product runner. | Use root `test.ps1` for the supported scope and profile. |
| Where profile values are set (register C-11) | Common settings live in root props across all six (`C-11` Done); verified static-CRT exceptions are `RedSalamander`'s `RedLauncher.exe` (D25) and `RedXe`'s `RedXeLauncher`, `AVControlCamera`, and `AVControlCameraSetup`. | Central props with documented static-CRT bootstrap/helper exceptions (`RedLauncher.exe` D25; `RedXe` helpers). |
| vcpkg restore model (register C-14) | All six native repositories use scripted project restore with the shared tool pin and baseline (`C-14` Done). Product contracts own their triplets. RedTilde uses static-md and sanitizer triplets. RedMonitor packages `yyjson.dll`. | Read each repository's `vcpkg.json`, `vcpkg-tool.json`, and build contract for current pins and triplets. |
