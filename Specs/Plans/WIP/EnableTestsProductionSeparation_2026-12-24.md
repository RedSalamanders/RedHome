# Production Release `ENABLE_TESTS` separation across repositories (2026-12-24)

Status: **ACTIVE**

This cross-repository plan tracks enforcement of the ecosystem rule in
[Shared-Engineering-Policies.md](../../../wiki/Shared-Engineering-Policies.md#8-production-release-vs-enable_tests-separation-zero-overhead-exceptions-only):
all self-tests, test probes, harnesses, synthetic capture fixtures, mock/fake stores, fault-injection hooks,
diagnostic test counters, and test-only `friend` declarations compile behind `ENABLE_TESTS` so Production Release
binaries ship clean, while Release behavioral and performance tests run on `Release` + `ENABLE_TESTS`.

## Exception admission criteria

An entry point may remain outside `ENABLE_TESTS` in Production Release only when **both** hold:

1. It is explicitly listed and justified in the owning repository's build or validation spec (for example,
   `--redmonitor-probe` under a sibling consumer contract, a minimal clean-extraction smoke, or an uninstrumented
   production measurement hook where `ENABLE_TESTS` instrumentation would skew CPU/memory readings).
2. It has **zero steady-state memory and CPU impact** during ordinary production execution (no always-on test
   allocations, counters, background workers, or hot-path branches).

## Per-repository audit and remediation queue

| Repository | Status | Scope to audit / fix |
| --- | --- | --- |
| `RedTilde` | Done (PR #287) | Closed `AQ-BUILD-02c` and `AQ-BUILD-03` in `RedTilde` PR #287: gated `Tests/Application.Tests.Performance.cpp`, `PerformanceProbe`, test-only friends (`DesignRefreshProbe`, `CloseProbe`, `PaperProfileProbe`, `PerformanceProbe`), `keepLegacyTestHook`, and benchmark/perf/diagnostic switches behind `ENABLE_TESTS`; Production Release compiles zero `Tests/` TUs and refuses all 22 gated switches with exit `2` and no data dir; `--capture` (clean-extraction smoke) and `--redmonitor-probe` remain documented zero-overhead exceptions. |
| `RedSalamander` | Audited (remediation queued) | Read-only deep audit completed (7 Critical/High leaks & overhead bugs + 12 Medium/Low coherency gaps). Key findings: uncached `GetEnvironmentVariableW(L"REDSALAMANDER_DIAGNOSTICS_ETW")` on ~3,400+ hot-path call sites in `Common/Helpers.h`; ungated `--crash-probe*`/`--crash-test` + `TestSupport` in `RedSalamander.exe`; ungated `--disconnect-after-batches`/`--protocol-version`/`--max-requests` + 5 env vars in `RedSalamanderSearchService`/`SearchServiceBroker`; ungated `FileSystemMtp` mock WPD backend, `ViewerWeb` debug snapshot `WndProc`, `ViewerSqlite` atomics/CAS loop, `ThemeCycleOverlayWindow` counters, `FileOperationArtifactRegistry` test func, `HostServices` automation check, `FileSystemDummy::_probedRenameSelfTest`, `RedConfigure::SelectPageForTest`; `Lang\RedConfigure-*.dll` leak and missing `FileSystemMtp.dll` / refusal smoke in `build-zip.ps1` / `PortablePackageSmoke.psm1`; `_DEBUG`-gated `RS_SEARCH_TEST_HOOKS` & 7 plugin self-tests dropping `Release + ENABLE_TESTS` CI coverage. Confirmed decisions: gate `--crash-probe*`/`--crash-test` behind `ENABLE_TESTS`, exclude `FileSystemDummy.dll` from Production ZIPs, keep `--redmonitor-probe`/`--etw`/`--perf` as documented zero-overhead exceptions (after caching ETW lookup), and promote `_DEBUG` plugin self-tests to `ENABLE_TESTS`. |
| `RedXe` | Done (PR #243) | Merged `RedXe` PR #243 (`a37414a`): gated host and all 8 plugin test exports/hooks/counters behind `ENABLE_TESTS`, fixed `SystemData.vcxproj` Debug wiring, excluded `LogiconProbe.exe` from Production packages, added PE32+ plugin export allowlist verification, replaced `--self-test` in Production smoke with `--help` omission + 9 exit-`2` refusals + Weather WARP capture smoke, and documented `--capture`/`--screenshot`, `--probe`, `--redmonitor-probe`, and `RedXeAVControlQueryProbeStatistics` as zero-overhead exceptions. |
| `RedPrism` | Wave 1 Done (PR #152); Wave 2 PR #153 open | Merged `RedPrism` PR #152 (`1e56c541`): enabled `ENABLE_TESTS` on the 4 standalone test projects regardless of configuration, gated 5 benchmark TUs, `--bench`/`--demo`/`--dpi`/`--isa` (plus `--self-test`/`--crash-probe*`), 18 unguarded `Run*SelfTest` defs, `RunBenchmark`, `ApplyDemo`, `UiBenchmark`/`UiCancellation`, hot-path `Renderer`/`KeyboardState`/`ChromeHost`/`CanvasOverlay` test hooks & counters, `ProjectStore::RequestedFailure`, `CrashDumps` probe helpers, and `HistoryWorkFixture` `friend` behind `ENABLE_TESTS`; documented `--capture`, `--screenshot`, and `--redmonitor-probe` as zero-overhead exceptions; expanded `package.ps1` smoke to `--help` omission + 8 exit-`2` refusals with isolated `LOCALAPPDATA`, and added `redprism --help` to `.ci/project.json`. Opened Wave 2 PR #153 (`0768f564`): gated all remaining dormant `*TestGate`/`*TestProbe` plumbing, `Runtime.Tests.*`/`Support.Tests.*` includes, test-only payload destructors, fault-injection hooks, and `*ForTest` inspection accessors across 103 files (20 in `Common/`, 83 in `RedPrism/`); preprocessor-aware static scan across 454 non-test files reports 0 unguarded leaks (only `UiCancellationFrame.h` `PresentAttempt::TestOnly` modeling `DXGI_PRESENT_TEST`); verified with `format.ps1 -Check` (1363 files), 8-profile 0-warning build matrix, full `x64 Debug`/`x64 Release` (`ENABLE_TESTS`)/`x64 ASan Debug` suites, ARM64/x64 `package.ps1`, and `validate.ps1`. |
| `RedMonitor` | Done (PR #210) | Merged `RedMonitor` PR #210 (`cb189cb`): gated Chrome/scrollback/ETW-burst harness, `--perf` / `PerfJsonl` sink and env vars, `Common.Tests.SandboxPath.h`, and test include dirs behind `ENABLE_TESTS`; cached `REDSALAMANDER_DIAGNOSTICS_ETW` in `support/Helpers.h`; refused all 13 gated switches/prefixes with exit `2` before initializing user state; updated `--help` to `RedMonitor` and omitted gated flags; aligned local `test.ps1` Release to `-ViewerTests true` + `-ProductionOnly` packaging; expanded `package.ps1` smoke to `--help` omission + 13 exit-`2` refusals with isolated `LOCALAPPDATA`, added `redmonitor --help` to `.ci/project.json`, and documented `--runtime-contract` as a zero-overhead exception. |
| `DxUi` | Pending audit | Audit `DxUi.lib` public headers and library sources for test-only hooks, debug/capture helpers, or `friend` declarations compiled into Release consumer libraries; ensure test-only hooks require explicit test builds without skewing consumer Production Release CPU/memory. |

## Verification and Done criteria

- For each repository:
  - Production Release (`package.ps1` / production-only build) compiles zero non-exempt test sources, harnesses, fixtures, mock stores, test counters, or test-only `friend` declarations.
  - Gated test/probe CLI flags refuse cleanly (before opening windows or creating profile/data directories) in Production Release, covered by `package.ps1` clean-extraction smoke.
  - Release behavioral and paired performance suites pass on `Release` + `ENABLE_TESTS`.
  - Every retained Production Release exception is documented in the owning build/validation spec with its zero-overhead rationale.
- Move this plan to `Specs/Plans/Done/` and remove its bullet from `Specs/Plans/WIP/README.md` only after all six repositories close their audits and remediation PRs.
