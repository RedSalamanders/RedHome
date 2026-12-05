# RedHome ecosystem audit remediation

**DONE · planned 1 December 2026 on local `1448806` · closed 5 December 2026 on `.ci-engine` `d8ace2938e23e4a325b235bb0e567d34b255af68`**

RedHome owns the audit routing, shared guidance and evidence index. The engine and native products own their changes and qualification. Keep the archived convergence item and evidence identities when routing the active audit. Review the current published main, receiving plan, and owning spec before changing a status. [Cross-repository remediation](../../WIP/Convergence_2026-11-17/EcosystemAuditRemediation_2026-12-01.md) · [Convergence queue](../Convergence_2026-11-17.md#implementation-queue) · [Published #240 evidence](https://github.com/RedSalamanders/RedHome/pull/240)

On 2 December, the shared CI pin and RedMonitor audit reached their recorded acceptance. The convergence ledger separately records RedSalamander's D25 acceptance. RH-01–RH-06 below record RedHome's closeout and test evidence. [Published pin and convergence evidence](https://github.com/RedSalamanders/RedHome/pull/244) · [D25 evidence](DeferredTests.md#d25-portable-launcher-acceptance) · [RedMonitor closeout](../../../../../RedMonitor/Specs/Plans/Done/EcosystemAuditRemediation_2026-12-01.md)

## RH-01 Make RedHome validation reproducible

- [x] Verify the documentation validator's clean detached engine binding against `.ci/project.json`. Use the reviewed pin and the documented sibling layout. Keep the reusable engine sibling and the pin checkout as distinct roles. Confirm `validate.ps1 -CheckSiblings` works from a fresh layout, and that a wrong engine pin still gives the actionable refusal.
- [x] Check internal and sibling references with the existing validator. Verify the small set of converted first-party web links with a bounded read-only check on their committed ref and target. Decide any automated web-link scope independently with the validator owner. Preserve offline validation for local files and avoid broad external link crawling.
- Implemented `Test-FirstPartyGitHubBlobLinks` in [Tools/WikiValidation.psm1](../../../../Tools/WikiValidation.psm1) (offline `git -C <sibling> cat-file -e <ref>:<path>`, mapping `main` to `origin/main` or `HEAD`), wired into [validate.ps1](../../../../validate.ps1) under `-CheckSiblings`, updated [.github/workflows/validate.yml](../../../../.github/workflows/validate.yml) to run the tooling test scripts and avoid `--depth 1` truncation on sibling history, and added 4 isolated fixture cases in [Tools/tests/Validation.Tests.ps1](../../../../Tools/tests/Validation.Tests.ps1) (`4/4` passed).

## RH-02 Reconcile each register row with what it owns

- [x] **B-05 and H-19.** Verified all five applications' `SettingsStore.schema.json` locations (`RedSalamander`, `RedMonitor`, `RedXe` under `Specs/` with `RedXe` `Settings/` staging and `"RedXe.settings.schema.json"` alias; `RedTilde` at root; `RedPrism` `Specs/SettingsStore.schema.json` added in RP-11 and verified by `package.ps1` + `SettingsSchema.Tests.ps1`) and distinguished direct 4/5-code swap-chain owners, `DxUi`-delegating owners + pins (`DxUi #333` API 6, `RedTilde` API 6 @ `912cb21f`, vs API 4 `RedSalamander`/`RedMonitor` awaiting D20), and standalone `ID2D1HwndRenderTarget` owners.
- [x] **G-01 and G-07.** Recorded the `73bae6d3` -> `deca88d3` -> `d8ace2938e23e4a325b235bb0e567d34b255af68` pin wave, Engine `#137`/`#138` standalone import repairs, and kept `#437` (`46263074530`) ARM64 runtime failure explicitly distinct from passing `#479` (`46851095076`) and `#481` (`46858490722`).
- [x] **H-09 and CV-5-07.** Kept `YYJSON_READ_JSON5 | YYJSON_READ_ALLOW_BOM` vs `RedTilde`'s Inf/NaN strip (`~YYJSON_READ_ALLOW_INF_AND_NAN`), finite-value validation contracts (`RedXe` RX-07 on `0f5b3d0c`), and preserved public restore parameters + shared toolchain helper vs `RedSalamander` bootstrap/registry checks distinct.
- [x] **C-11 and D25.** Recorded `RedXe`'s three evaluated static-CRT helpers (`RedXeLauncher`, `AVControlCamera`, `AVControlCameraSetup`) while preserving D25's `RedLauncher.exe` bootstrap and production acceptance scope.
- [x] **D21 and the Ghostty gate.** Preserved `#435`'s missing pre-merge native receipt named exception, kept `#472`, `#474`, `#478`, `#479`, and `#481` separate, and updated the Ghostty gate in `DeferredTests.md` to cite `External/TerminalEngine/GhosttyRuntimeLock.v1.json`, `Specs/Build/Build_UnifiedCI.md`, and the committed authorized disposition `External/TerminalEngine/GhosttyAdvisoryDispositions.v1.json` in `RedSalamander` PR #509 (`c3d4f3b88`).
- [Divergence register](DivergenceRegister.md) · [D21](../Convergence_2026-11-17.md#decided) · [Evidence ledger](DeferredTests.md)

## RH-03 Refresh stale wiki facts and normalize portable references

- [x] Updated `RedTilde` to `v1.0` / `DxUi` API 6, added `RedPrism` and `RedXe` schema entries, and replaced fragile WIP/old-SHA guidance links with stable owner/index routes while preserving exact immutable commits for historical evidence.
- [x] Removed machine-specific paths (`D:\RedSalamander.Perf`, `D:\Archive\RedSalamanders-20261117`, `\\rubygloom\Multimedia`, `D:\RedHome`) from shared guidance and `AGENTS.md`, routing D14 recovery references to [CleanupRunbook.md](CleanupRunbook.md) and using portable placeholders (`<drive>:\<Project>.Perf`, `<path-to-RedHome>`, UNC network shares).
- [Wiki index](../../../../wiki/Index.md) · [Architecture](../../../../wiki/Ecosystem-Architecture.md) · [Working from RedHome](../../../../wiki/Working-From-RedHome.md)

## RH-04 Correct eight shared skill and reference gaps

| Skill or reference | Change and check |
| --- | --- |
| Modern C++ style | Reconciled all six root `.clang-tidy` configs/exclusions, CI-04 compiler-free vs native status, and `H-06`/`C-09` completion across all five apps. [Style reference](../../../../.agents/skills/modern-cpp-windows/references/cpp-style.md) |
| Spec workflow | Updated all six command maps for `validate.ps1`, `validate-skills.ps1`, `validate-specs.ps1` (`E-01` Done) and `RedXe` canonical `--capture`. [Repository facts](../../../../.agents/skills/spec-workflow/references/repository-facts.md) |
| Performance resources | Reconciled `performance-paired.ps1` and `benchmark.yml` availability across all six repos, distinguishing availability from calibrated receipts, and recorded `Measurements/TestRuns/`. [Performance resources](../../../../.agents/skills/performance-resources/SKILL.md) |
| WIL and modern C++ | Updated `DxUi` `ControlHost` `#327` (`~309` `wil::com_ptr` sites remaining) and `RedSalamander` `#368`/`#483`/`#484` + `<wil/com.h>`/`<wil/resource.h>` guards. [WIL RAII](../../../../.agents/skills/wil-raii/SKILL.md) |
| Native build | Updated `.build\Intermediate\...` (`C-04`), `C-11` static-CRT exceptions, `Get-Help ./build.ps1` routing, `ASan Debug` outputs, `-ImpactBase origin/main`, `Measurements/TestRuns/`, `RedTilde` `v1.0`, `RedMonitor` `package.ps1`, and `DxUi` `validate.ps1`. [Native build](../../../../.agents/skills/native-build/SKILL.md) |
| Crash dumps | Corrected owner-specific exit mechanisms (`TerminateProcess` vs `__fastfail`), full probe switches across all five apps, `RedXe` `RX-04` raw address, `RedSalamander` `AcquireTestDirectory`, and `RedPrism`/`RedMonitor` `.build/crash-probe-artifacts`. [Crash dumps](../../../../.agents/skills/crash-dumps/SKILL.md) |
| App settings | Linked per-app `Core_Settings.md`, preserved `RedXe` root/`dock` unknown preservation vs closed pages/plugins, retired/forbidden keys, incompatible v3/v4 retention, `RedPrism` `Specs/SettingsStore.schema.json`, and `RedTilde` root schema. [App settings](../../../../.agents/skills/app-settings/SKILL.md) |
| Test evidence | Reconciled `RedPrism` and `RedMonitor` bare `test.ps1` / `-Full` / `Tests/test-scopes.json` / `Measurements/` and `RedSalamander` live `Testing_RunEvidence.md` + `Measurements/TestRuns/`. [Test evidence facts](../../../../.agents/skills/test-evidence/references/repository-facts.md) |

- [x] Verified all refreshed skill facts against sibling `origin/main` checkouts and validated with `validate.ps1` and `validate.ps1 -CheckSiblings`. [Skill catalog](../../../../wiki/Skill-Catalog.md)

## RH-05 Keep the active evidence queue concise

- [x] Created [OpenObligations.md](OpenObligations.md) keyed by Owner, Item/Row, Exact Input Scope, Earlier Run / Failed Verdict (anchored into `DeferredTests.md`), and Next Required Receipt; preserved every `#anchor` in `DeferredTests.md`; and linked `OpenObligations.md` from `DeferredTests.md`, `Convergence_2026-11-17.md`, `EcosystemAuditRemediation_2026-12-01.md`, and `wiki/Working-From-RedHome.md`.
- [Convergence plan](../Convergence_2026-11-17.md) · [Test ledger](DeferredTests.md) · [Open obligations](OpenObligations.md)

## RH-06 Report workspace freshness and hosted evidence explicitly

- [x] Added read-only upstream freshness (`Synced`, `Ahead (+N)`, `Behind (-N)`, `Diverged (+A/-B)`, `NoUpstreamRef`), `FETCH_HEAD` age (`NoFetch`), local `origin/ci-state:state.json` snapshot reading, and `-Live` (`Offline`, `MatchesSnapshot`, `RunFinishedAfterSnapshot`) without switching, fetching, or rewriting any checkout in [WorkspaceStatus.psm1](../../../../Tools/WorkspaceStatus.psm1) and [Get-WorkspaceStatus.ps1](../../../../Tools/Get-WorkspaceStatus.ps1).
- [x] Labeled `-Hygiene` branch/worktree counts explicitly as a read-only inventory (not a prune directive), preserved `-Harness` and `-AsObject`, and verified all eight offline fixture scenarios plus CLI checks in [Get-WorkspaceStatus.Tests.ps1](../../../../Tools/tests/Get-WorkspaceStatus.Tests.ps1) (`8/8` passed).

## Closeout

- [x] Resolved RH-01–RH-06, verified `validate.ps1`, `validate.ps1 -CheckSiblings`, `Tools/tests/Validation.Tests.ps1`, `Tools/tests/Get-WorkspaceStatus.Tests.ps1`, and `Tools/Get-WorkspaceStatus.ps1` (default, `-Hygiene -Harness`, and `-Live`), refreshed [EcosystemAuditRemediation_2026-12-01.md](../../WIP/Convergence_2026-11-17/EcosystemAuditRemediation_2026-12-01.md), and archived this execution record under `Specs/Plans/Done/Convergence_2026-11-17/`.
