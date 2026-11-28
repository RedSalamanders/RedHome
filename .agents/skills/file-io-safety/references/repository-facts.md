# File I/O safety: repository facts

Product-specific facts only. Common rules are in [SKILL.md](../SKILL.md). The replace sequence, which still differs, is the skill's `Differences To Converge` row H-25.

| Repository | Contract | Files it reads and writes | Helper | Kept because |
| --- | --- | --- | --- | --- |
| RedTilde | [Specs/Core/Core_FileSafety.md](../../../../../RedTilde/Specs/Core/Core_FileSafety.md) | Markdown documents (Unicode open and save, dirty prompts, external conflicts, recovery), printing output | `Common/Storage.cpp`, `RedTilde/Printing.cpp` | Document editing exists only in RedTilde |
| RedMonitor | [Specs/Core/Core_Architecture.md](../../../../../RedMonitor/Specs/Core/Core_Architecture.md) | Log import and transactional export | `support/LocalFileTransaction.h` | Log import and export exist only in RedMonitor |
| RedPrism | [Specs/IO/IO_ProjectFormat.md](../../../../../RedPrism/Specs/IO/IO_ProjectFormat.md), [Specs/IO/IO_ImageCodecs.md](../../../../../RedPrism/Specs/IO/IO_ImageCodecs.md) | `.prism` projects, image import and export, settings | `Common/ProjectStore.cpp`, `Common/ImageCodecs.cpp`, `Common/SettingsStore.cpp` | Product formats |
| RedXe | [Specs/Core/Core_Settings.md](../../../../../RedXe/Specs/Core/Core_Settings.md) | Settings | `RedXe/Settings.cpp` (`CommitTemporaryFile`) | Settings only |
| RedSalamander | [File operations](../../../../../RedSalamander/Specs/FileSystem/FileSystem_FileOperations.md), [guarded user output](https://github.com/RedSalamanders/RedSalamander/blob/main/Specs/Core/Core_SharedHelpers.md), [settings](https://github.com/RedSalamanders/RedSalamander/blob/main/Specs/Core/Core_Settings.md) | File operations, settings, viewer exports, file lists and local archive outputs | File-operation engine and plugins, `Common/LocalFileTransaction.h`, `Common/GuardedSaveDialog.h` | Product behavior and recovery |
| DxUi | None | None: the library reads and writes no user file | None | Library |

## RedTilde

- Stage/validate before replacing the current document. Preserve BOM/EOLs, reject NUL/invalid UTF-8 and the actual editor capacity.
- Save with an owned same-directory temporary, flush and atomic replace; failed or cancelled operations preserve dirty state/path. The contract then uses `ReplaceFileW` for an existing destination or `MoveFileExW` for a new destination. An existing document whose `ReplaceFileW` returns `ERROR_NOT_SUPPORTED`, `ERROR_INVALID_FUNCTION` or `ERROR_CALL_NOT_IMPLEMENTED` may use the contract's recovery-protected in-place writer, as a hardlink save does.
- Bind a replacement to the external file version the user accepted, including the picker confirmation and explicit overwrite. Hold the guard through publication. A competing creation or unprotectable version leaves the pending save available. Worker completion must match the session and snapshot. Later edits remain dirty. [RedTilde #186](https://github.com/RedSalamanders/RedTilde/pull/186)
- Recovery is per-session and never overwrites originals.
- Use isolated directories for failure/conflict/cancel tests; never touch the user's unrelated files.

## RedMonitor

- Retain strict streaming UTF-8/UTF-16LE validation and byte/line budgets: retention of 100,000 lines and 64 MiB of UTF-16 text, and 100,000 search matches (its contract).
- Open streams on an owned cancellable worker; a failed or cancelled open never replaces the document. Export writes strict UTF-8 with a BOM through a sibling temporary and an atomic replace.
- File workers publish by request identity. Cancel/failure preserves the current document or destination.
- Settings commits hold a write-denying guard for the accepted version, recheck before primary replacement and classic fallback, and use non-replacing publication for a new file. [RedMonitor #125](https://github.com/RedSalamanders/RedMonitor/pull/125)
- Text export observes the destination before the overwrite prompt and sends the accepted identity to the worker. The worker denies writes while replacing and preserves competing creations. [RedMonitor #135](https://github.com/RedSalamanders/RedMonitor/pull/135)
- Exercise invalid encoding, boundary sizes, cancellation and write/replace faults. `support/LocalFileTransaction.h` has the fault hooks (for example `FailNextLocalFileTransactionFlush`).

## RedPrism

- Guard the accepted versions of image exports and settings files through publication. Keep the submitted edits and newer external file on conflict. Use non-replacing publication when creating a new destination.
- For project archives, guard the accepted archive through rename. For project folders, verify the accepted tree and validate the recovery tree before retiring it. The product contract owns the archive and folder recovery checks. [RedPrism #88](https://github.com/RedSalamanders/RedPrism/pull/88)

## RedXe

- RedXe's settings store validates the applied stamp on a guard handle, flushes an owned sibling temporary, rechecks the path identity and uses `FileRenameInfoEx` with POSIX semantics while the guard stays open. The documented final check-to-rename window and the classic-rename fallback need coverage under D23. A refused persist retains the in-memory change. `CopyFileAtomically` and `CommitTemporaryFile` refresh the deployed schema. [RedXe settings contract](../../../../../RedXe/Specs/Core/Core_Settings.md)

## RedSalamander

- Capture the accepted destination revision before the overwrite prompt and carry it through staging. `LocalFileTransaction::CommitGuarded` flushes the private stage and verifies the held destination before moving it to an owned recovery sibling. The stage publishes into a vacant name. A competing creation wins and the caller reports any retained original. Verify the Ex and classic rename paths. [Guarded output contract](https://github.com/RedSalamanders/RedSalamander/blob/main/Specs/Core/Core_SharedHelpers.md)
- The settings store also writes the pending recovery record before displacement and verifies the recovery sibling on restart. The product's settings contract owns that journal. [Interrupted settings saves](https://github.com/RedSalamanders/RedSalamander/blob/main/Specs/Core/Core_Settings.md#interrupted-save-recovery)
