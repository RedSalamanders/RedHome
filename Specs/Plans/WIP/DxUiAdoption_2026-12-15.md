# DxUi API 6 adoption and qualification

The [dependency matrix](../../../wiki/Dependency-And-CI-Matrix.md) routes to the owning locks. This record tracks the coordinated changes and gates. A workspace change takes effect in another checkout only after that repository accepts it.

## Producer

The last [successful native baseline](https://github.com/RedSalamanders/DxUi/actions/runs/49153067372) at review time was `f967fdff`. Use that revision for the API 4 ports. RedSalamander and RedTilde already use API 6 and can address their current integration issues on their own pins.

The [newer run](https://github.com/RedSalamanders/DxUi/actions/runs/49388895446) at `aa298ad7` failed the x64 embedded motion check and ARM64 Release geometry compilation. Recheck both on the same corrected candidate and require successful native Release and SDK packaging before advancing to that candidate. See the [DxUi qualification ledger](../../../../DxUi/Specs/Plans/WIP/RemainingWork_2026-11-04.md) and [consumer contract](../../../../DxUi/Specs/Build/Build_ToolchainAndConsumption.md).

## Consumer gates

| Owner | Acceptance evidence to collect |
| --- | --- |
| [RedSalamander](../../../../RedSalamander/Specs/Plans/WIP/README.md) | SQLite attach refusal and reopen, live settings through both preview panes, source policy identity and offline notices. |
| [RedTilde](../../../../RedTilde/Specs/Plans/WIP/README.md) | Print-preview scrolling to both boundaries with and without animation, primary pointer dispatch and packaged notice links. |
| [RedPrism](../../../../RedPrism/Specs/Plans/WIP/README.md) | Application clock, next deadline and idle behavior, device recovery, settings and provider shutdown. |
| [RedXe](../../../../RedXe/Specs/Plans/WIP/README.md) | AV Control module registration and teardown, both embedded views, live settings, touch and pen routing. Check contact IDs again on a qualified revision with pointer details. |
| [RedMonitor](../../../../RedMonitor/Specs/Plans/WIP/README.md) | Host and provider lifetime, both child windows, re-show after deferred paint and unchanged header-only SDK. |

Each owner records scoped tests, six builds, native execution, applicable sanitizer, accessibility, input and performance results and clean package extraction independently. Verify source and SDK notices against the actual lock. Keep remaining platform or device checks open. Review the support branch separately once published consumer locks are verified.

## Local results on 16 December 2026

All five working-tree locks specify API 6. RedPrism, RedXe and RedMonitor moved from API 4 to the successful baseline above. RedTilde retained that baseline and RedSalamander retained its existing API 6 revision. The newer producer still needs Release qualification before consumer adoption.

All six projects built the test-enabled x64 and ARM64 Debug, ASan Debug and Release profiles. Both production architectures built for each application. The initial clean x64 SDK from `aa298ad7` passed extraction and consumer smoke testing before the two native visibility fixes.

[DxUi #409](https://github.com/RedSalamanders/DxUi/pull/409) rebuilt all six profiles at [`cb733c827`](https://github.com/RedSalamanders/DxUi/commit/cb733c827333a64fa14d0bb584fdacba0c7e3ced). The separate x64 production build and extracted consumer passed for local API 6 SDK candidate `0.1.2544`. Its ZIP SHA-256 is `EFC315343583B6CC71FDC5B593B8384A5BB7F5298B1CB09C6E61A96B17E58F4F`. The two ASan builds, ARM64 Debug build and x64 Debug Rendering run passed on replay after disk-space interruptions. No release was published.

The application drafts are [RedSalamander #533](https://github.com/RedSalamanders/RedSalamander/pull/533), [RedTilde #277](https://github.com/RedSalamanders/RedTilde/pull/277), [RedPrism #148](https://github.com/RedSalamanders/RedPrism/pull/148), [RedXe #238](https://github.com/RedSalamanders/RedXe/pull/238) and [RedMonitor #207](https://github.com/RedSalamanders/RedMonitor/pull/207). Each keeps the API 6 revision described above.

| Owner | Observed on x64 | Remaining work |
| --- | --- | --- |
| DxUi | Four Rendering and eleven WindowHost cases passed without skips in each x64 profile. Native hide released the backdrop scratch and restored matching pixels. On the Radeon 860M both Release modes returned the 8.75 MiB above the closed reference within five frames. | The nominal surface return was 55.3% against the separate 90% target. Retain the performance investigation, desktop animations-off replay, native ARM64 tests and extracted ARM64 SDK consumer. |
| RedSalamander | SQLite refused attachment, reopened and delivered one close callback. Viewer timing and directory workload replays passed. The broad tooling entry remained failed. | Replay the two-pane settings route with a desktop. Repeat the symbolic-link fixtures with the required privilege and rerun the tooling aggregate. Requalify concurrent File Operations changes separately. |
| RedTilde | The print-preview case passed on all x64 profiles. Symbolic-save setup failed with Windows error 1314. Both portable archives passed structural checks. | Repeat symbolic-save with link creation available. Complete the ARM64 package command check natively. |
| RedPrism | Application and isolated failure probes passed. The ASan prepared-display smoke passed on replay with the original deadline. | Keep device, accessibility and performance acceptance separate from these correctness runs. |
| RedXe | All native scopes passed across attempts, including late worker completion and provider-held module retirement. | Repeat the unavailable Settings reparse fixture and exercise physical input. |
| RedMonitor | Regression, ETW and hidden toolbar checks passed on all x64 profiles. Both Release packages passed archive checks. | Complete live interaction and native ARM64 checks. |

**HOLD** for native ARM64 execution, desktop and physical-device scenarios, installed command aliases and performance acceptance. The local handoff under RedHome's `.build/qualify-20261215/` includes `qualification.md`, `build-matrix.csv` and `local-archives.md`. These local files record component results, original failures, replays and package hashes. The owning repositories retain their release gates.
