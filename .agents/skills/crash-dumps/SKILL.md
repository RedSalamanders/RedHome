---
name: crash-dumps
description: Record a crash as a local minidump and pending marker from a fault path that allocates nothing, show it at the next start, and prove it with isolated child-process probes, across RedSalamanders C++ applications. Use when installing or changing a crash handler, adding a failure path that must leave a dump, changing dump retention or the restart prompt, or adding a crash probe. Never for uploading anything.
---

# Crash Dumps

Read the target repository's crash contract first; [references/repository-facts.md](references/repository-facts.md) names it, with the handler's files, artifact names, and probe switch. This skill applies in every application; the repository's `AGENTS.md` and `Specs/` win on any conflict. Investigating a dump that already exists is a different task: `RedSalamander` has the repository-local [red-salamander-crash-forensics](../../../../RedSalamander/.agents/skills/red-salamander-crash-forensics/SKILL.md) skill for it.

## Install

- Install the crash handler first, right after the command line is parsed and before any window, COM, UI, or worker thread exists. Initialize every piece of crash-path state there, including the event other faulting threads wait on and the preloaded DbgHelp.
- Initialization returns an `HRESULT` and fails startup when the crash-path state cannot be created; an application never runs without its handler.
- Every fatal path ends in one filter: the unhandled-exception filter, `std::terminate`, the invalid-parameter handler, the pure-call handler, and `SIGABRT`. The filter writes the dump and the marker, then ends the process through the owner's exit mechanism (`TerminateProcess` with the exception/failure code in `RedPrism`, `RedTilde`, `RedXe`, `RedMonitor`, and `TerminateProcess` with `__fastfail` fallback in `RedSalamander` and `RedMonitor`'s fatal assertion helper).

## The Fault Path

- **It allocates nothing.** Fixed `wchar_t` buffers, `swprintf_s`, `CreateFileW`, `MiniDumpWriteDump`, and DbgHelp loaded before the fault. A heap corruption is the case it exists for; keep it that way.
- **One dump per crash.** A recursive fault on the dumping thread gives up. Another faulting thread waits on the pre-created event until the dump and marker attempt finishes.
- **Keep recovery work out of the fault path.** Limit writes to the product's local crash artifacts and pending marker. Leave settings, document recovery and allocating log flushes to healthy execution.

## Local Only

Never upload, never open a network connection, never phone home; there is no telemetry. The dump and its marker stay in the application's local crash folder.

## The Next Start

- Dump retention and marker inspection run on an ordinary, healthy start only, never in the fault handler.
- On the next healthy interactive start, consume the pending marker once and show one prompt naming the local dump. Preserve product recovery choices, including RedSalamander's implicated-plugin action. Headless runs leave the user's pending notice intact.
- The agreed adoption target (H-16, D24) keeps each product's newest ten post-adoption dumps and their associated sidecars. Identify the new collection positively, for example by a versioned directory, and preserve all pre-adoption and unrelated evidence. Prune owned pairs on a healthy start. Cover ten and eleven entries, legacy evidence and a repeated restart in an isolated fixture.
- The self-test, screenshots, demos, benchmarks, and every other harness run never touch the user's crash folder: no pruning, no prompt, no dump.

## Probes And Tests

- Nothing in the crash path runs in a harness switch except the crash probe. The probe installs the handler with a directory it is given, in an isolated child process with its own data root, and raises an access violation. `test.ps1` requires a nonzero exit, one dump above zero bytes, and a marker naming it.
- Run the ordinary probe before any window or COM initialization. A worker probe faults from worker threads, overlapping, and still produces one dump and one marker.
- In an AddressSanitizer build the probe raises a custom exception code instead of an access violation, because the sanitizer runtime reports access violations itself and exits before any filter runs. Real ASan detection is a separate check from the crash probe.
- In-process tests cover the writer without an exception, pruning, and the marker; they use the product's acquired test sandbox. A test never installs the handlers in its own process ([test-evidence](../test-evidence/SKILL.md) routes test-process failures away from dialogs instead).
- Verify the dump and pending marker, the ordinary restart behavior, and real ASan detection separately; one passing does not show the others.

## Repository Facts

Crash contracts, handler files, artifact names, crash folders, retention, the next-start prompt, and probe switches for every repository: [references/repository-facts.md](references/repository-facts.md).

## Differences To Converge

| Topic | Today (per repository) | Common target |
| --- | --- | --- |
| Artifacts, retention, and the next-start prompt (register H-16) | All five applications publish local reports and a one-time interactive restart notice. Healthy starts keep the newest ten owned dumps and associated sidecars, and preserve legacy evidence. Product filenames, pending-report handling and recovery actions are in the repository facts. | Follow D24 and retain each product's remaining source-bound restart and prompt replays. |
| Crash handler coverage and contract (register H-24) | All five applications own `Specs/Core/Core_CrashHandling.md` and route the unhandled exception, `std::terminate`, invalid parameter, pure virtual call and `SIGABRT` paths to their local writers. DxUi's host owns its crash reporting. | Verify the product's fatal-path probes on the required profiles. |
| Crash-probe switch (register E-13) | All five applications accept `--crash-probe`. RedXe and RedSalamander also preserve `--crash-test`. Use the owning contract for worker and stack-overflow probes. | Use the canonical `--crash-probe` vocabulary and preserve compatibility aliases declared by the product. |
