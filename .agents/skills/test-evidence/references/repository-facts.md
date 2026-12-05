# Tests and evidence: repository facts

Product-specific facts only. Common rules are in [SKILL.md](../SKILL.md) and [patterns.md](patterns.md). Switch names, entry points, and evidence folders that differ between repositories are also rows of the skill's `Differences To Converge` table.

## Where each repository states its gates

| Repository | Validation contract | Run evidence | Evidence folder | Root test entry point |
| --- | --- | --- | --- | --- |
| RedPrism | [Specs/Testing/Testing_Validation.md](../../../../../RedPrism/Specs/Testing/Testing_Validation.md) | [Specs/Testing/Testing_RunEvidence.md](../../../../../RedPrism/Specs/Testing/Testing_RunEvidence.md); benchmarks in [Testing_Benchmarks.md](../../../../../RedPrism/Specs/Testing/Testing_Benchmarks.md) | `Measurements/` for new evidence. Historical records retain their paths. | Bare `test.ps1` runs affected scopes via `Test-Changes.ps1`; `-Full` runs all 9 registered suites; `-Suites` selects explicit suites |
| RedTilde | [Specs/Testing/Testing_Validation.md](../../../../../RedTilde/Specs/Testing/Testing_Validation.md); performance in [Testing_Performance.md](../../../../../RedTilde/Specs/Testing/Testing_Performance.md) | [Specs/Testing/Testing_RunEvidence.md](../../../../../RedTilde/Specs/Testing/Testing_RunEvidence.md) | `Measurements/` | `test.ps1` selects affected scopes and accepts `-Suite`, `-Suites`, `-Full` and `-Interactive`. `performance-paired.ps1` runs paired performance checks. |
| RedMonitor | [Testing_Validation.md](../../../../../RedMonitor/Specs/Testing/Testing_Validation.md) | [Testing_RunEvidence.md](../../../../../RedMonitor/Specs/Testing/Testing_RunEvidence.md) | `Measurements/` | Bare `test.ps1` runs affected scopes via `Test-Changes.ps1`; `-Full` runs all scopes for the profile; `-IncludeLiveEtw` / `-Suites` for explicit gates |
| RedSalamander | [Specs/Testing/Testing_PerformanceValidation.md](../../../../../RedSalamander/Specs/Testing/Testing_PerformanceValidation.md), [Testing_SelfTests.md](../../../../../RedSalamander/Specs/Testing/Testing_SelfTests.md) | [Testing_RunEvidence.md](../../../../../RedSalamander/Specs/Testing/Testing_RunEvidence.md), `Measurements/TestRuns/README.md`, `Specs/TestRuns/README.md` | `Measurements/TestRuns/` for new curated evidence. Historical `Specs/TestRuns/` records retain their paths. | `test.ps1` and `Test-Changes.ps1` expose the pinned shared scopes. `Tools/Run-AllTests.ps1` owns native execution. |
| RedXe | The owning domain spec of the change (its `AGENTS.md`, "Before declaring a change complete") | [Specs/Testing/Testing_RunEvidence.md](../../../../../RedXe/Specs/Testing/Testing_RunEvidence.md) | `Measurements/` | `test.ps1` (affected suites), `-Full`; `measure-runtime.ps1`, `measure-av-views.ps1` |
| DxUi | [Specs/Testing/Testing_Validation.md](../../../../../DxUi/Specs/Testing/Testing_Validation.md) | [Specs/Testing/Testing_RunEvidence.md](../../../../../DxUi/Specs/Testing/Testing_RunEvidence.md) | `Measurements/` | `test.ps1`, `-Interactive`, `-ParallelSuites`; `Test-PrePush.ps1`; `performance-paired.ps1` and the hosted `benchmark.yml` |

## Failure reports and keyboard state

| Repository | Fact | Where it is defined | Kept because |
| --- | --- | --- | --- |
| RedPrism | Every suite's `wmain` starts with `RedPrismTestFailureReports::RouteAwayFromDialogs()`, so a failed CRT or STL check ends the run with its report and exit code 3. A new suite answers `--failure-report-self-test` and is added to the list of suites in `Tests/BuildProcessTests/FailureReportTests.ps1`, which runs the switch of each one. | `Tests/Support/Support.Tests.FailureReports.h` | Helper and test list are RedPrism's |
| RedPrism | Input code reads modifiers through `KeyboardState::Held` and `Read`. Hidden self-test drivers set the expected state through `KeyboardState::Write`. | `RedPrism/KeyboardState.h` | Application-owned modifier state |
| RedXe | `RedXeFailureReports::RouteAwayFromDialogs`; `test.ps1` runs `--failure-report-self-test` | `Common/FailureReports.h` | Helper name |
| DxUi | `DxUiTestFailureReports::RouteAwayFromDialogs`; suites answer `--failure-report-self-test` | `Tests/Support/Support.Tests.FailureReports.h` | Helper name |
| RedSalamander, RedMonitor | `RedSalamander::TestSupport::RouteFailureReportsAwayFromDialogs`. RedSalamander runs `--failure-report-self-test` from `Tools/Tests/FailureReportRouting.Tests.ps1`. RedMonitor runs it from `test.ps1 -Suites Regression` for every selected native test entry point. | `Tests/TestSupport/TestSupport.Tests.FailureReports.h` | RedMonitor's regression checks exit 3 and the stderr marker in Debug and ASan Debug, and exit 0 in test-enabled Release. |
| RedTilde | `RedTildeTestFailureReports::RouteAwayFromDialogs` runs before crash-handler installation in the applicable test modes. `test.ps1` invokes `--failure-report-self-test` when all four native groups run. | `RedTilde/Main.cpp`, `Tests/Application.Tests.FailureReports.h`, `test.ps1` | One native test executable with four case groups |
| RedTilde | Hidden editor and print-preview cases use `ScopedSynthetic` and write the expected modifiers through `KeyboardState::Write`. | `RedTilde/KeyboardState.h`, `Tests/Application.Tests.Core.cpp`, `Tests/Application.Tests.Printing.cpp` | Application-owned modifier state |

## RedPrism

Suites:

| Executable | Scope | Notes |
| --- | --- | --- |
| `HostTests` | Pure host functions, worker/scheduler state and lifetime, DirectWrite glyph presence, STRINGTABLE of `RedPrism.exe` | Scheduler gates may create a message-only HWND; no visible window or device. `--asan-probe` is the sanitizer probe |
| `DocumentTests` | `Common/Document.*`, `DocumentHistory`, `TransformEdit`, `Selection` (Clipper2), `BrushStroke` (sparse rasters, the CPU kernel), `Heal`, `ImageFilters`, `WarpStroke` | CPU only |
| `IoTests` | `ProjectStore`, `ImageCodecs` | Needs COM (`CoInitializeEx`), writes under `%TEMP%\RedPrism.IoTests` |
| `CompositionTests` | `CanvasRenderer`, `CanvasViewport`, `GpuBrushCoverage` (the compute brush against the CPU kernel), sparse upload and stroke preview | Creates its own WARP device; reads pixels back |
| `RedPrism.exe --self-test --warp` | Window + swap chain + chrome + composition lifetime | Hidden; exit 0 only when every assertion holds |
| `RedPrism.exe --screenshot` | Harness captures for docs and specs | `Common/WindowCapture.cpp`; never Computer Use |
| `RedPrism.exe --bench brush` | The legacy 4K brush benchmark on the selected device (`--warp` for WARP) | Prints `BRUSH BENCH` lines; record them under `Specs/TestRuns/`, never as a gate |

Registered `Tests/test-scopes.json` scopes: `Host`, `Document`, `Composition`, `Stress`, `Performance`, `Captures`, `Tooling`, `Format` (`IO` and `Runtime` are registered directly in `test.ps1` for clipboard-admitted full/explicit runs).

Product rules:

- Assertions are `Expect(condition, "suite.case")`. On a golden failure print the actual values (`PrintPixels`).
- Goldens are independent numeric expectations: the repository-local [numeric-goldens](../../../../../RedPrism/.agents/skills/numeric-goldens/SKILL.md) skill. Keep existing legacy goldens unchanged.
- GPU tests use 2×2 documents with `LayerSampling::Nearest` unless the case is about sampling; `Harness::Render` invalidates, composes and reads back BGRA rows.
- Fixture manifests are hand-written JSON checked in under `Tests/IoTests/Fixtures/`; the PNG assets are generated by the test (`EncodePngFile`). Remove stale files before writing (`std::filesystem::remove`). `MinimalManifest(version, extraLayerFields, extraRootFields)` injects overrides first so yyjson's first-key-wins lookup sees them.
- Negative cases assert the exact `ProjectIoStatus` / `ImageCodecStatus` / `DocumentStatus`.
- Brush goldens compare the two coverage engines, sparse and dense sampling, and stroke against source-over coverage within a named tolerance (2/255) rather than against fixed pixels; "never materialized" is asserted with `Raster::IsMaterialized()` after commit, thumbnail, display and the next stroke.
- ASan Debug: parser and tile code must pass there before a phase closes.

## RedTilde

- Native test filenames use `Scope.Tests.Behavior.cpp/.h` (its validation contract).
- Use `--capture --scenario` for captures, `--crash-probe` for isolated faults and `test.ps1 -Interactive` for focus tests under the desktop lease.
- For S5, follow [the performance contract](../../../../../RedTilde/Specs/Testing/Testing_Performance.md) and use `performance-paired.ps1`.

## RedMonitor

Choose the needed scope:

```powershell
./validate.ps1
./Tests/Tooling.Tests.ps1
./test.ps1 -Platform x64 -Configuration Debug
./test.ps1 -Platform x64 -Configuration Debug -IncludeLiveEtw
./Test-Changes.ps1 -Explain -Mode Full
```

Registered `Tests/test-scopes.json` scopes: `Regression`, `LiveEtw`, `ContainedInstallation`, `Validation`, `Format`, `Tooling`.

- The first two commands check tooling without a native build.
- Bare `test.ps1` runs affected scopes via `Test-Changes.ps1`; `-Full` runs all scopes for the selected profile; explicit `-IncludeLiveEtw` adds the real transport roundtrip and treats permission denial as failure.
- `-SkipBuild` requires an exact successful source/profile/artifact receipt.
- Full/PrePush also require the other profiles and installation controls named by `Test-Changes.ps1`.

## RedSalamander

The former RedSalamander `perf-validation` skill supplied the [performance workflow](../SKILL.md#performance-evidence) and the [shared-process rules](patterns.md#shared-process-suites). RedSalamander owns its behavioral contracts in `Specs/Testing/Testing_PerformanceValidation.md` and `Specs/Testing/Testing_SelfTests.md`.

- **Deterministic validation**: prefer `--commands-selftest` for real UI/window paths, `--compare-selftest` for Compare/search engine paths, and `--fileops-selftest` for file-operation paths.
- **Protected scenarios**, for example: warm Find Files progress storm; cold folder open with icon churn; FileOps pre-calc cancel; Compare Directories content-progress queue churn.
- **Metric prefixes**: `find.ui.*`, `compare.ui.*`, `FileOps.*`, `render.*`, `icons.*`.
- **Archive**: put new curated runs under `Measurements/TestRuns/<Profile>/<Area>/<RunId>/`; retain historical records under `Specs/TestRuns/<MachineHash>/<Area>/...`. Keep `results.json`, `trace.txt`, and `perf_metrics.jsonl` intact. Curation, size limits, and `Tools\Test-TestRunArchive.ps1` are in `Measurements/TestRuns/README.md` and `Specs/TestRuns/README.md`.

### Operation Startrail planning scenarios

Changes to affected-set planning, evidence lookup, or resume must measure `validation.plan.warm_explain_ms`, `validation.plan.cold_snapshot_ms`, and the controlled `validation.plan.fileops_resume_avoided_ms` comparison. Emit component timings for snapshot acquisition, hashing, plan construction, evidence verification, serialization, and runner launch. Archive same-machine evidence under `Specs/TestRuns/<MachineHash>/Validation/<RunId>/`; treat cross-machine comparisons as directional and never use estimated savings as a trust decision.

Report Git discovery, content hashing, canonicalization, impact matching, schema validation, evidence lookup, receipt-closure binding, and entry fingerprints separately. If Commands remains a monolithic executable, archive `validation.plan.fileops_resume_avoided_ms` as blocked with zero Full avoidance; a focused family process is not an independently reusable payload. Use an existing same-machine Validation archive as baseline only when the fixture/profile still match.

## RedXe

- Before declaring a change complete: build the affected configuration, run `test.ps1 -Full` (or `Test-Changes.ps1 -Mode PrePush`), and satisfy the validation contract in the owning domain spec. Rendering changes keep the WARP smoke test green. `test.ps1 -Full` also validates crash capture in an isolated child process (register A-18 records the conflict with scoped testing).
- Use `--capture <png>` for captures, `--crash-probe <directory>` for isolated faults and `--self-test --warp` for a hidden production smoke. The prior `--screenshot` and `--crash-test` forms remain available.

## DxUi

- Interactive suites: `test.ps1 -Interactive` (and `-InteractiveAutoStart`, only after the person at the desktop agrees to automatic start and the time).
- `-SkipBuild` requires the current build attestation and the complete native test-source/artifact receipt; a missing or stale identity fails closed.
