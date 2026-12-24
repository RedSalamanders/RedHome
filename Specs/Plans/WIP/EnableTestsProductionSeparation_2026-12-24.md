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
| `RedSalamander` | Pending audit | Inventory `ENABLE_TESTS` vs Production Release across app, plugins, `RedLauncher`, and `RedSalamanderSearchService`; gate self-tests, probes, harnesses, mock/fault hooks, and test-only `friend` declarations behind `ENABLE_TESTS`; ensure `Release` + `ENABLE_TESTS` serves Release testing and `package.ps1` refuses gated flags before touching user state. |
| `RedXe` | Pending audit | Audit `--capture`, `--screenshot`, `--crash-probe`, `--crash-test`, `--self-test`, harness fixtures, and test-only `friend` declarations; separate Production Release packaging from `Release` + `ENABLE_TESTS`; document any retained minimal smoke or zero-overhead measurement exception in `Specs/Build/`. |
| `RedPrism` | Pending audit | Audit `--self-test`, `--screenshot`, `--bench`, `--crash-probe`, and test-only `friend` declarations; confirm Production Release packages exclude test/fixture/benchmark code except explicitly documented zero-overhead exceptions. |
| `RedMonitor` | Pending audit | Audit test/probe/capture entry points and test-only `friend` declarations; verify Production Release packaging excludes non-exempt test code while keeping contract-required `--help`/`--version` and documented zero-overhead hooks. |
| `DxUi` | Pending audit | Audit `DxUi.lib` public headers and library sources for test-only hooks, debug/capture helpers, or `friend` declarations compiled into Release consumer libraries; ensure test-only hooks require explicit test builds without skewing consumer Production Release CPU/memory. |

## Verification and Done criteria

- For each repository:
  - Production Release (`package.ps1` / production-only build) compiles zero non-exempt test sources, harnesses, fixtures, mock stores, test counters, or test-only `friend` declarations.
  - Gated test/probe CLI flags refuse cleanly (before opening windows or creating profile/data directories) in Production Release, covered by `package.ps1` clean-extraction smoke.
  - Release behavioral and paired performance suites pass on `Release` + `ENABLE_TESTS`.
  - Every retained Production Release exception is documented in the owning build/validation spec with its zero-overhead rationale.
- Move this plan to `Specs/Plans/Done/` and remove its bullet from `Specs/Plans/WIP/README.md` only after all six repositories close their audits and remediation PRs.
