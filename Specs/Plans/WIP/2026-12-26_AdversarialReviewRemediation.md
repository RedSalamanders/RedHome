# Five-Day Adversarial Code Review Remediation (2026-12-26)

Consolidated remediation plan for the verified findings from the strictly read-only adversarial code review covering the five-day window `2026-12-21T15:49:29+01:00` to `2026-12-26T15:49:29+01:00` across all RedSalamanders repositories.

Per the [date-first naming policy](../../../wiki/Shared-Engineering-Policies.md#9-date-first-naming-for-newly-created-specs-and-plans), this plan uses `YYYY-MM-DD_<Topic>.md`. This file sequences cross-repository remediation; durable behavior and validation contracts belong in each owning repository's `Specs/` directory, and each repository tracks its own PR and `Changes/` fragment.

## Frozen Audited Scope

| Repository | Audited Refs / Working Tree | 5-Day Code Diff |
| --- | --- | --- |
| `RedSalamander` | `origin/main` (`== HEAD`): `040d55aa9..5b06f5607` (12 commits) | 70 files, +2,857 / -914 |
| `RedTilde` | `origin/main` (`198aef5..12017e8`) + checked-out `ej/recent-regression-fixes-20261225` (`12017e8..592a820`) | 63 files, +4,990 / -777 |
| `RedXe` | `origin/main` (`2dfa138..91573b2`, 1 commit ahead of local `main`) + `ej/redxe-slice-4-20261226` (`91573b2..3d80db4`) | 89 files, +2,134 / -706 |
| `RedPrism` | `origin/main` (`788a9b4f..927f0dcd`, PR #152–#153) + dirty tree on `ej/follow-windows-animation-20261225` | 129 files, +2,568 / -304 + 4 dirty C++ files |
| `RedMonitor` | `origin/main` (`== HEAD`): `f9faebe..cb189cb` (PR #210) | 14 files, +279 / -92 |
| `DxUi` | `origin/main` (`d913ddae3..e19e8a4d9`, PR #417/#418/#419) + `ej/dxui-motion-polish-20261226` (`e19e8a4d9..c6314323d`) | 167 files, +53,621 / -2,256 + 6 polish files |
| `RedHome` | `origin/main` (`bfa8058..076daa9`) + `8b365fe` | Docs/policy only (`ENABLE_TESTS` tracker) |
| `RedSalamanders/.github` | `d8ace29` | 0 commits |

> **Evidence boundary**: Strictly read-only static inspection; no builds, tests, or packaging scripts were executed during the audit. Every High and key Medium finding was verified against the exact source bytes at the cited ref.

> **Branch & worktree hygiene**: Create each remediation branch in a dedicated `.build/` worktree anchored on the specified base ref so in-flight work is preserved: `RedPrism` has 7 dirty files on `ej/follow-windows-animation-20261225` over `788a9b4f`; `RedTilde` is ahead of `origin/main` on `ej/recent-regression-fixes-20261225`; `DxUi` local `HEAD` is an older branch while `origin/main` is `e19e8a4d9` and `ej/dxui-motion-polish-20261226` is at `c6314323d`.

**Changed since the audit** (checked 2026-12-26):

- `RedXe` slice 4 is merged: `origin/main` is `475907e` (PR #245), with the same content as the audited `3d80db4`.
- `RedSalamander` `origin/main` is `bcd8b0f8d` (PR #571), which changes documentation only.
- `RedTilde` `592a820` is a local commit: no remote branch contains it.

## Finding Counts

| Severity | Count | Repositories |
| --- | --- | --- |
| High | 8 | `RedSalamander` (2), `RedPrism` (1), `DxUi` (5) |
| Medium | 28 | `RedSalamander` (3), `RedTilde` (6), `RedXe` (4), `RedPrism` (2), `RedMonitor` (3), `DxUi` (10) |
| Low | 11 | `RedSalamander` (2), `RedTilde` (2), `RedXe` (2), `RedPrism` (1), `RedMonitor` (1), `DxUi` (3) |

*(47 individually tracked findings: High #1–#13, Medium RS-M1..3 / RT-M1..5 / RX-M1..4 / RP-M1 / RPD-M2 / RM-M1..2 / DX-M1..8, and Low #1–#10.)*

Identifiers keep their original names so that references stay valid. The counts above use the current severity. A second reading of the code on 2026-12-26 changed six severities: High #3, #4, #6, #7 and #8 are now Medium, and DX-M2 is now Low. Each item gives the reason.

## Cross-Repository Execution Order

| Wave | Priority | Focus | Repositories | Can Parallelize? |
| --- | --- | --- | --- | --- |
| **Wave 0** | **P0 — Immediate** | Data loss, security metadata stripping, S3 unsafe rollback (High #1 and #2 first); then the Medium and Low items of both repositories | `RedSalamander`, `RedTilde` | Yes (independent) |
| **Wave 1** | **P1 — Memory Safety** | Control lifetimes across re-entrant callbacks and OOB `_selectedIndex` (High #9–#13) in `DxUi` PR #418; then hardening for a host destroyed in its own callback (High #6–#8, now Medium) | `DxUi` (producer) | Independent of app waves |
| **Wave 2** | **P1 — Build/Release Integrity** | `ENABLE_TESTS` ODR UB, hidden `MessageBoxW` hang, false-green `LOCALAPPDATA` checks, leaked Production test helpers | `RedMonitor`, `RedPrism`, `RedXe` | Yes (all 3 in parallel) |
| **Wave 3** | **P2/P3 — Closeout** | `RedHome` tracker updates, shared `LOCALAPPDATA` testing note, `DxUi` pin follow-up | `RedHome` | After Waves 0–2 |

Consumer repositories pin `DxUi` via `DxUi.lock.json`, so Wave 1 lands on `DxUi` `main` first; consumer pin bumps follow under [DxUiAdoption_2026-12-15.md](DxUiAdoption_2026-12-15.md).

---

## Wave 0 (P0): Data Integrity & Security Regressions

### Wave 0A — `RedSalamander`

- **Base ref**: `origin/main` `bcd8b0f8d` (documentation-only change after the audited `5b06f5607`; the line numbers below are the same in both)
- **Suggested branch**: `ej/i71-review-fixes-20261226`
- **Changes fragment**: `Changes/2026-12-26-fileops-s3-drive-remediation.md`

- [ ] **High #1 — `PROTECT_MOVE_PUBLICATION` breaks ADS, Mark of the Web (`Zone.Identifier`), and EAs on UNC SMB Managed Moves** (`5b06f5607`, `#570`, High confidence)
  - **Locations**: `Plugins/FileSystem/FileSystem.cpp:9253-9262` (`FileSystem::CreateExclusiveWriter`), `Plugins/FileSystem/FileSystem.cpp:3355-3370` (`CopyBackupMetadataStreams`), `Plugins/FileSystem/FileSystem.cpp:4495-4518` (`LocalBoundObject::TransferMetadataToImpl`), `RedSalamander/FolderWindow.FileOperations.State.cpp:24144-24146` (`CrossFileSystemBridge::CreateStage`)
  - **Root cause & impact**: For Managed Moves to UNC SMB (`protectMovePublication = true`), `CreateExclusiveWriter` creates the stage file with `dwShareMode = FILE_SHARE_READ` (omitting `FILE_SHARE_WRITE`) and keeps it in `txn.ownedStage`. During Phase 8 (`FILESYSTEM_METADATA_TRANSFER_FINALIZE`), `CopyBackupMetadataStreams` calls `ReopenExactFile(exactDestination, GENERIC_WRITE, destination)`, which unconditionally fails with `ERROR_SHARING_VIOLATION` (`0x80070020`). Files with MOTW (`Zone.Identifier`), named ADS, or EAs trigger false metadata-loss prompts and strip MOTW/ADS/EA (or block the move); plain files pay a failing reopen per file and record `ERROR_SHARING_VIOLATION` in `firstFailure`.
  - **Fix**: Stop calling `ReopenExactFile(exactDestination, GENERIC_WRITE, destination)` in `CopyBackupMetadataStreams`. `exactDestination` already holds `GENERIC_WRITE` and `Win32FileWriter` has closed before `FILESYSTEM_METADATA_TRANSFER_FINALIZE`; write backup streams directly through `exactDestination` (or a same-process `DuplicateHandle` after resetting/guarding the file pointer with `SetFilePointerEx(..., 0, FILE_BEGIN)`). Verify `BackupWrite` does not disturb the handle's metadata/delete disposition.
  - **Test**: Add a Managed Move regression test in `RedSalamander/SelfTest/FileOperations/` moving a file carrying both `Zone.Identifier` and a custom named ADS to an NTFS UNC share (loopback or registered SMB share), asserting ADS/MOTW survive on the destination, zero metadata-loss prompts fire, and `firstFailure == S_OK`.

- [ ] **High #2 — `RS-RT-15` broke S3 `If-Match` `404 NoSuchKey` handling, bypassing precondition protection and triggering `RollbackTransfer`** (`83362b62b`, `#561`, High confidence)
  - **Locations**: `Plugins/FileSystemS3/FileSystemS3.Internal.h:368-393` (`HresultFromConditionalWriteError`), `Plugins/FileSystemS3/FileSystemS3.S3.cpp:991`, `:1161`, `:1278`, `:1556`, `Plugins/FileSystemS3/FileSystemS3.Directory.cpp:3625-3632`, `:5589-5595` (`RunDebugS3FailureMappingSelfTest`)
  - **Root cause & impact**: When an S3 conditional replacement (`!destinationMustNotExist`, `If-Match: <etag>`) targets a key deleted concurrently, AWS S3 returns HTTP `404` with `exceptionName == "NoSuchKey"`. Line 377 excludes `"NoSuchKey"` alongside `"NoSuchBucket"` and `"NoSuchUpload"`, mapping it to `ERROR_FILE_NOT_FOUND` instead of `ERROR_REVISION_MISMATCH`. `FileSystemS3.Directory.cpp:3625` then bypasses `ERROR_REVISION_MISMATCH` and calls `failCopy(ERROR_FILE_NOT_FOUND, false)` -> `RollbackTransfer`, risking stale restores over a concurrently mutated key; `CrossFileSystemBridge` misses `replaceRefused` and aborts instead of re-evaluating the vanished occupant.
  - **Fix**: Add a `bool hasCopySource` parameter (or separate helper) to `HresultFromConditionalWriteError`. For single-key conditional replacements (`!destinationMustNotExist && !hasCopySource`, i.e., `PutObject` / `CompleteMultipartUpload`), map `404 NoSuchKey` to `HRESULT_FROM_WIN32(ERROR_REVISION_MISMATCH)` (keeping `NoSuchBucket`/`NoSuchUpload` as `ERROR_FILE_NOT_FOUND`). For `CopyObject` with `!destinationMustNotExist`, probe source existence on `404 NoSuchKey` (or conservatively return `ERROR_REVISION_MISMATCH` unless source is confirmed missing).
  - **Test**: Update `RunDebugS3FailureMappingSelfTest` to assert real `"NoSuchKey"` (not synthetic `"OtherNotFound"`). Add a fake-S3 test in `Plugins/FileSystemS3/FileSystemS3.Tests.FakeS3.cpp` where the destination vanishes right before `PutObject`/`CompleteMultipartUpload`, asserting `ERROR_REVISION_MISMATCH` and zero `RollbackTransfer` calls.

- [ ] **Medium RS-M1 — `ConfirmDirectCopyMetadataLoss` (`RS-RT-18`) fails plain files & has `probe` -> `openParent` TOCTOU** (`83362b62b`)
  - **Location**: `Plugins/FileSystem/FileSystem.FileOps.cpp:4786-4820` (`ConfirmDirectCopyMetadataLoss`)
  - **Root cause & impact**: Copying a plain file (zero ADS/MOTW/EA) to FAT32/exFAT/non-ADS SMB fails with `ERROR_SHARING_VIOLATION` when the parent directory denies `FILE_SHARE_DELETE`, because line 4798 fails before checking whether the source has any metadata to lose. Line 4803 also reuses closed `probe`'s stale volume `flags` instead of querying `GetVolumeInformationByHandleW(directory.get(), ...)` on the pinned handle (TOCTOU if parent is redirected between `probe.reset()` and `openParent()`).
  - **Fix**: Query `GetVolumeInformationByHandleW(directory.get(), ...)` on the pinned `directory` handle. When `openParent()` fails with `ERROR_SHARING_VIOLATION`, inspect `ReadCopyMetadataConsentSnapshot` first and return `S_OK` when `(presentFeatures & unsupported) == 0u` (fail closed otherwise).
  - **Test**: Add regression coverage for both a plain file and an ADS/MOTW file copied to a non-ADS destination whose parent is held with `DELETE` access.

- [ ] **Medium RS-M2 — `GoogleDriveFileWriter::Commit` fails to poison writer state after indeterminate/size-mismatched `UploadResumable`** (`83362b62b`)
  - **Location**: `Plugins/FileSystemGoogleDrive/FileSystemGoogleDrive.cpp:5040-5054` (`GoogleDriveFileWriter::Commit`)
  - **Root cause & impact**: Returning `ERROR_IO_INCOMPLETE` when `UploadResumable` fails or returns `!published.sizeKnown || published.sizeBytes != _position` leaves `_committed == false` and `_failureStatus == S_OK`, letting repeat `Write()`/`Commit()` calls on the same COM `IFileWriter` duplicate/overwrite an already-published Drive object.
  - **Fix**: Latch `_failureStatus = hr` (or `ERROR_IO_INCOMPLETE`) before returning on any failure from or after `UploadResumable`.
  - **Test**: Extend `Plugins/FileSystemGoogleDrive/FileSystemGoogleDrive.Tests.FakeDrive.cpp` to invoke `Commit()` and `Write()` again after a missing-`sizeKnown` `Commit()`, asserting `ERROR_IO_INCOMPLETE` and zero extra upload requests.

- [ ] **Medium RS-M3 — Inter-commit race between `PROTECT_MOVE_PUBLICATION` (`#570`) and `ResolveDeleteIdentity` (`#568`/`#569`), plus mapped SMB drives excluded** (`be9b956c5`, `bb43afb3e`, `5b06f5607`)
  - **Location**: `Plugins/FileSystem/FileSystem.cpp:9002-9034`, `:9253`, `RedSalamander/FolderWindow.FileOperations.State.cpp:13278-13289`, `:24144`
  - **Root cause & impact**: When a `5b06f5607`-protected Managed Move holds a UNC file with `FILE_SHARE_READ` (denying `DELETE`) while a concurrent mixed SMB Delete runs `ResolveDeleteIdentity`, `DELETE | FILE_READ_ATTRIBUTES` hits `ERROR_SHARING_VIOLATION` and silently degrades to `FILE_READ_ATTRIBUTES`, re-introducing the NAS creation-time mismatch fixed by `bb43afb3e`. Both `#569` and `#570` also gate on syntactic `IsUncPath` instead of `IsRemoteStoragePath` + `IsOnlineDirectSmbHandle`, excluding mapped SMB drive letters (`Z:\...`).
  - **Fix**: Avoid silent fallback to `FILE_READ_ATTRIBUTES` when `hostHoldsSmbRoot` is deferring behind a `FILE_SHARE_READ`-protected publication (fail closed or defer corroboration). Evaluate extending `IsUncPath` guards to `IsRemoteStoragePath` + `IsOnlineDirectSmbHandle` per I71 scope.
  - **Test**: Add an integration test pairing a `PROTECT_MOVE_PUBLICATION`-held file with a concurrent split SMB Delete.

- [ ] **Low #1 — `RemoveSourceAfterRecycleRefusal` logs wrong diagnostic ID** (`c2a01ec08`)
  - **Location**: `RedSalamander/FolderWindow.FileOperations.State.cpp:21258-21262`
  - **Fix**: Select `unavailableRoute != nullptr ? IDS_FILEOPS_NOTE_DISCARD_SOURCE_NO_RECYCLE_BIN : IDS_FILEOPS_NOTE_DISCARD_SOURCE_RECYCLE_REFUSED` (matching the sibling fix at `:21177`).

- [ ] **Low #2 — `CreateCrashCleanedTempSnapshot` can return `S_OK` on `GetTempPathW` length overflow** (`83362b62b`)
  - **Location**: `Plugins/ViewerSqlite/ViewerSqlite.Engine.cpp:713-718`
  - **Fix**: Return `requiredChars == 0u ? HRESULT_FROM_WIN32(GetLastError()) : HRESULT_FROM_WIN32(ERROR_FILENAME_EXCED_RANGE)`.

- **Validation**: `.\format.ps1 -Check`, `.\validate.ps1`, and `.\test.ps1` (Affected -> PrePush, including FileOps, S3, GoogleDrive, and ViewerSqlite suites).

---

### Wave 0B — `RedTilde`

- **Base ref**: `ej/recent-regression-fixes-20261225` `592a820` (local only: push or merge it before starting from another checkout; rebased/merged after `origin/main` `12017e8`; avoids merge conflicts in `CustomDictionary.cpp`, `FileOps.cpp`, and `Application.Printing.cpp`)
- **Suggested branch**: `ej/review-remediation-20261226`

- [ ] **Medium (tracked as High #3) — `CustomDictionary::PersistLocked` never saves again in a session once `_stamp.exists` is false and the file exists** (`origin/main` `2fcb16b` & `b5d0ed8`, High confidence)
  - **Locations**: `Common/CustomDictionary.cpp:572-590`, `Common/Storage.cpp:780-789`, `Tests/Application.Tests.Spelling.cpp:886-898`
  - **Root cause & impact**: (1) If two instances load while `custom-dictionary.txt` does not exist and the first creates it, the second gets `ERROR_REVISION_MISMATCH` at every save, because line 573 returns when `!_stamp.exists`. (2) On the deleted-file retry path (`b5d0ed8`, lines 583–588), `_stamp = {};` is set *before* the retry succeeds, so a concurrent recreate or a transient write error leaves the session in the same state. Added words stay in memory for the session and are lost when it ends.
  - **Severity**: Medium, not High. The file on disk is never damaged and the failed save is returned to the caller.
  - **Behavior change**: the refusal in (1) is deliberate today. `AQ-PROOF-01c` records it ("preserving concurrent-create refusal when `!_stamp.exists`") and `Editor.SpellingCustomDictionaryCodecsAndSafety` requires it. This fix replaces that rule with: *a dictionary created by another writer is merged, never overwritten*. State the new rule in `Specs/Editor/Editor_Markdown.md` (portable custom dictionaries) in the same change.
  - **Fix**: Remove `|| ! _stamp.exists` from line 573, so the existing reload-merge-retry path runs. For the deleted-file retry, pass a local empty `FileStamp` to the write and assign `_stamp` only after `SUCCEEDED`.
  - **Test**: Change the `concurrent-create.dic` case: `AddWord` succeeds on disk, and the file holds both `External` and `LocalRaceWord`. Keep its guarantee that the external content survives. Add multi-instance first-run merge and delete-then-concurrent-recreate merge tests in `Tests/Application.Tests.Spelling.cpp`.

- [ ] **Medium RT-M1 — `RenameItem`, directory `PasteItem`, and `DeleteDirectoryBounded` omit `ExtendedWin32Path`, breaking `>= MAX_PATH` operations** (`008fb80`, `04966fc`)
  - **Location**: `Common/FileOps.cpp:450`, `:471`, `:540`, `:615`, `:620`, `:714`, `:816`, `:1106`, `:1138`, `:1188`, `:1358`
  - **Fix**: Wrap all remaining `CreateFileW`, `CreateDirectoryW`, `MoveFileExW`/`MoveWithinVolume`, and `RemoveDirectoryW` path arguments in `ExtendedWin32Path(...)`.
  - **Test**: Add `>= 260`-char regression tests for `RenameItem` and directory `PasteItem` (Copy, same-volume Move, cross-volume Move) in `Tests/Application.Tests.MultiFolderFiles.cpp`.

- [ ] **Medium RT-M2 — `Application::Print` can print stale cached bibliography while revalidation is queued or after external `.bib` deletion** (`d21d3c3`, `ae5d6a3`)
  - **Locations**: `RedTilde/Application.Printing.cpp:118-135`, `RedTilde/PaperProfile.cpp:1360-1375`
  - **Root cause & impact**: `PaperBibliographyLoader::Request(..., revalidate=true)` sets `_state->queued = _state->revalidate = true` without setting `_state->pending = true`. `Application::Print` only delegates to the print worker when `_paperBibliography.Pending() || FAILED(_paperBibliography.LastError())`, so printing immediately after `.bib` deletion (even after `WM_ACTIVATE` queues revalidation) prints stale cached references instead of failing with `IDS_PRINTBIBLIOGRAPHYFAILED`.
  - **Fix**: Expose `PendingOrQueued()` or unconditionally reset `job.document.paperAppearance` and set `job.document.paperProfilePending = true` whenever `job.document.allowBibliography` is true and the paper metadata declares a non-empty `bibliography`.
  - **Test**: Add a test in `Tests/Application.Tests.Printing.cpp` that settles a valid `.bib`, deletes it, triggers `WM_ACTIVATE` (and direct `Ctrl+P`), and asserts `IDS_PRINTBIBLIOGRAPHYFAILED`.

- [ ] **Medium RT-M3 — 1-copy collate fix (`008fb80`) bypassed in `ApplyJobOptions`/`MergeDeviceMode` when reducing copies from `>1` (collated) to `1`** (`008fb80`)
  - **Locations**: `RedTilde/Application.Printing.cpp:173-189`, `RedTilde/Printing.cpp:756-833`
  - **Root cause & impact**: `ApplyJobOptions` seeds `desired = SettingsFrom(*mode)` (inheriting `dmCollate = DMCOLLATE_TRUE` from the prior 2-copy `DEVMODEW`) and only overwrites `desired.collate` when `selection.collate` is engaged. `MergeDeviceMode` then sends `DM_COPIES=1, DM_COLLATE=TRUE` and fails with `ERROR_NOT_SUPPORTED` on drivers that clear collate for 1 copy.
  - **Fix**: Clear `desired.collate.reset()` in `ApplyJobOptions` when `desired.copies <= 1u && !selection.collate`, and skip asserting `applied.collate == requested.collate` in `MergeDeviceMode` when `requested.copies <= 1u`.
  - **Test**: Add a `DEVMODEW` transition test (2-copy collated -> `copies = 1, collate = std::nullopt`) in `Tests/Application.Tests.Printing.cpp`.

- [ ] **Medium RT-M4 — DECISION: should a single-file `PasteItem` Copy enforce `MaximumCopyBytes` (64 MiB)?** (`2fcb16b`, `04966fc`)
  - **Location**: `Common/FileOps.cpp:222-359`, `:1396-1402`
  - **Today**: directory copies and cross-volume single-file moves enforce the limit; a single-file Copy (`CopyFileByHandles`) does not.
  - **To decide first (product owner)**: enforcing it makes RedTilde refuse single-file copies over 64 MiB that work today. Do not implement either option before the answer. If the limit is not wanted for a single file, record that in the owning file-safety spec and close this item without a code change.
  - **Fix, if the limit is wanted**: Pass a `remainingCopyBytes` budget into `CopyFileByHandles`, reject `FileStandardInfo.EndOfFile > remainingCopyBytes` upfront, and enforce cumulative bytes copied inside the `ReadFile`/`WriteFile` loop (returning `HRESULT_FROM_WIN32(ERROR_FILE_TOO_LARGE)`).
  - **Test**: Add a `> 64 MiB` sparse single-file Copy test, asserting the decided behavior, in `Tests/Application.Tests.MultiFolderFiles.cpp`.

- [ ] **Medium RT-M5 — `RecoveryService::State::Worker` creates/deletes `.lease` files before pinning `self->root` against reparse points** (`2fcb16b`)
  - **Location**: `Common/Recovery.cpp:96-101`, `:690-696`, `:858-863`
  - **Fix**: Replace `std::filesystem::create_directories(self->root)` with `EnsurePinnedDiskDirectory(...)` (fail closed if reparse-rejected), add `FILE_FLAG_OPEN_REPARSE_POINT` + `VerifyDiskHandle` in `Lease()`, and move `Close()` in `RecoveryService::Initialize` after `TrySubmitThreadpoolCallback` succeeds.
  - **Test**: Add a recovery test pointing `dataDirectory / L"Recovery"` to a junction and asserting no `.lease` files are created or deleted in the target.

- [ ] **Low #3 — `DocumentInfo.cpp` front-matter skipping misses TOML (`+++`) and CR-only (`---\r`) front matter** (`2fcb16b`)
  - **Location**: `Common/DocumentInfo.cpp:100-120`
  - **Fix**: Match the first line body (after optional `\ufeff`) against `L"---"` (closed by `L"---"` or `L"..."`) and `L"+++"` (closed by `L"+++"`) across `\r\n`, `\n`, and `\r`. Add Outline regression cases.

- [ ] **Low #4 — Production Release accepts test-only `--scenario` names** (`2fcb16b`)
  - **Locations**: `RedTilde/Main.cpp:272-273`, `RedTilde/Application.CaptureScenarios.cpp`, `package.ps1:170`, `:175`
  - **Constraint**: do NOT gate the `--scenario` switch itself. `package.ps1` runs the production executable with `--capture <png> --scenario compose-light`, a documented exception, and `--capture` requires a scenario name.
  - **Fix**: In Production Release, accept only the scenario names the package smoke needs (`compose-light` today). Refuse every other name with CLI code `2` before profile paths or the crash handler are set up, instead of throwing into `FailUnexpected()` and writing a minidump. Gate the code of the refused scenarios behind `#if defined(ENABLE_TESTS)`. First check which build the capture commands in `docs/README.md` and `docs/screenshots/README.md` need, and update them.
  - **Test**: In `package.ps1`, keep both `compose-light` smokes passing and add a refusal check for one test-only name (exit `2`, no data directory).

- **Validation**: `.\format.ps1 -Check`, `.\validate.ps1`, `.\Test-Changes.ps1 -Mode PrePush`, and `.\package.ps1` clean-extraction smoke.

---

## Wave 1 (P1): `DxUi` Memory Safety & Re-Entrancy Hardening

### Wave 1A — `DxUi` (Producer)

- **Base ref**: `origin/main` `e19e8a4d9` (land core/control fixes here first; then rebase `ej/dxui-motion-polish-20261226` `c6314323d` on top for Low #9)
- **Suggested branch**: `ej/dxui-reentrancy-and-hardening-20261226`
- **Line numbers**: they refer to `e19e8a4d9`, except Low #9, which exists only on the motion polish branch. `47502320b` on that branch rewrites much of `DxUi.Grid.cpp` and `DxUi.Tree.cpp`: agree the order of High #11–#13 and DX-M7 with its owner first.
- **Coordinated DxUi plan**: [Older faults follow-up](https://github.com/RedSalamanders/DxUi/blob/main/Specs/Plans/WIP/OlderFaultsFollowUp_2026-12-23.md) already logs related faults (`F2`, `F8`, `F9`, `F20`, `F21`, `F22`). Where an item below names one, correct them together and update both plans.

#### Priority 1 — High Severity Control UAFs and OOB State

An embedded host's invalidation or wake can run application code that destroys the control ([controls and layout](https://github.com/RedSalamanders/DxUi/blob/main/Specs/UI/UI_ControlsAndLayout.md)), so these paths must survive it.

- [ ] **High #9 — Re-entrancy out-of-bounds `_selectedIndex` via `PreparePageChange` in `TabControl::SetSelectedIndex` & `TabControl::SelectTab`** (`e19e8a4d9`, High confidence)
  - **Location**: `src/Controls/DxUi.Controls.cpp:12047-12075`, `:12612-12676`
  - **Root cause & impact**: Both validate `index < _tabs.size() && _tabs[index].visible` *before* `PreparePageChange(index)` (which invokes application `leaving->Paint`/`PaintOverlay`), then assign `_selectedIndex = index` afterward without re-validating (`SelectTab` writes `_selectedIndex = index` and calls `MoveSelectionPosition(from)` before `FindTabIndex`). The stale index then reaches an unchecked read: a later tab removal evaluates `_tabs[_selectedIndex.value()].visible` (`:11851`) after lowering an index past the end by only one.
  - **Fix**: Capture target page identity + lifetime token before `PreparePageChange`, and immediately after `PreparePageChange` re-resolve via `FindTabIndex` and verify visibility before assigning `_selectedIndex` or calling `MoveSelectionPosition`/`FinishPageChange`.

- [ ] **High #10 — Re-entrancy use-after-free in `Expander::OnMouseUp` and two places in `Expander::Tick`** (`e19e8a4d9`, High confidence)
  - **Location**: `src/Controls/DxUi.Expander.cpp:712-714`, `:722-737`, `:797-807`
  - **Fix**: In `OnMouseUp`, take `GetLifetimeToken()` at entry and verify `!lifetime.expired() && GetHost() == &host` after `ReleaseMouseCapture()` and after `InvalidateHeader(host, false)`. In `Tick`'s `repaint` lambda, capture `&lifetime` and check `if (lifetime.expired()) return;` between `AssignAccess::InvalidateFrame(*this)` and `GetContent()`. Do the same in the landing block above it (`:712-714`, a collapse whose parent stopped gliding): its condition calls `GetContent()` before it tests `lifetime.expired()`.

- [ ] **High #11 — Re-entrancy use-after-free & iterator invalidation in `Grid::AdvanceRowAvailability` and `Tree::AdvanceRowAvailability`** (`e19e8a4d9`, `c6314323d`, High confidence)
  - **Locations**: `src/Controls/DxUi.Grid.cpp:7043-7068`, `src/Controls/DxUi.Tree.cpp:3017-3045`
  - **Fix**: Guard with `GetLifetimeToken()`, checking `!lifetime.expired() && GetHost() == &host && _rowState` after `Invalidate(host)` / `RequestAt`, and iterate `placeholderRowRects` by index (or snapshot) checking liveness after each `InvalidateInk` call.

- [ ] **High #12 — Re-entrancy use-after-free in `Grid::NotifyRowStatesChanged` and `Tree::NotifyRowStatesChanged` after tooltip calls** (`e19e8a4d9`, `c6314323d`, High confidence)
  - **Locations**: `src/Controls/DxUi.Grid.cpp:2486-2508`, `src/Controls/DxUi.Tree.cpp:1375-1384`
  - **Fix**: Capture `GetLifetimeToken()` before `host->BeginTooltipHideDelay()`, and return early if `lifetime.expired() || GetHost() != host` after `BeginTooltipHideDelay()` and `ClearTooltip()`.

- [ ] **High #13 — Null-dereference & stale `Motion&` UAF across re-entrant wake/invalidation calls** (`e19e8a4d9`, `c6314323d`; High confidence on `TabControl::Tick`/`Grid::AdvanceLoop`/`Grid::Tick`, Medium-High on `MenuBar`/`Grid::SyncScrollbarAnimation`/`SyncMenuRowHighlight`)
  - **Locations**: `src/Controls/DxUi.Controls.cpp:11536-11542` (`TabControl::Tick`), `:10232-10275` (`MenuBar::SyncHighlightMotion`); `src/Controls/DxUi.Grid.cpp:7172-7179`, `:7246-7259`, `:7496-7502`; `src/Controls/DxUi.Menu.cpp:1828-1865`
  - **Fix**: Guard `TabControl::Tick` with `if (_motion && ...)`; check `guard.IsCurrent()` / `!lifetime.expired() && GetHost() == &host && _motion` after `RequestAt` in `Grid::Tick`/`Grid::AdvanceLoop`; avoid holding `Motion&` across `MoveAnimated`/`MoveScrollbarHot` in `MenuBar::SyncHighlightMotion`, `Grid::SyncScrollbarAnimation`, and `SyncMenuRowHighlight`.

#### Priority 2 — Host Destroyed in Its Own Callback (Medium)

The [input specification](https://github.com/RedSalamanders/DxUi/blob/main/Specs/UI/UI_InputAndAccessibility.md) requires the application to keep a host alive until its dispatch has returned. High #6 and #7 therefore need an application that breaks the contract. They are hardening, consistent with the `NativeHostCall` guards other host entry points already have, and they follow Priority 1.

- [ ] **Medium (tracked as High #6) — Use-after-free of `ControlHost` in `ControlHost::RenderInitialFrameForShow()`** (`e19e8a4d9`, High confidence)
  - **Location**: `src/Controls/DxUi.WindowHost.cpp:2756-2789`
  - **Root cause & impact**: No `NativeHostCall` guard protects `FlushPendingPointerMove()` or `Render(nullptr, true)` (including W10.1's `EndFrameInFlight()` -> `LandUnseenPictures()` page detach/destructor callbacks). On destruction, `restoreMode` writes `_renderPresentMode` and lines 2780–2787 read/write `_nativeAttachmentRevision`, `_hiddenReleaseRequest = 0u`, and `_frameReadyForShow` on freed `this`.
  - **Fix**: Add `const NativeHostCall hostCall(*this);`, guard `restoreMode` with `if (hostCall.IsAlive())`, and return `false` immediately if `!hostCall.IsAlive()` after `FlushPendingPointerMove()` and after `Render(nullptr, true)`.

- [ ] **Medium (tracked as High #7) — Use-after-free of `ControlHost` in `PaintExtentAccess::CaptureRemovedChild()` -> `RenderSnapshotBody()`** (`e19e8a4d9`, High confidence)
  - **Locations**: `src/Controls/DxUi.PanelLayoutGlide.cpp:258-315`, `src/Controls/DxUi.PageTransition.cpp:878-900`
  - **Root cause & impact**: `Panel::TakeChild()` runs outside a frame render (no `NativeHostCall`), opens `TextLayoutPaintScope(*host, true)`, and executes arbitrary application code in `child.Paint(host)`. If `child.Paint(host)` destroys `host`, three consecutive UAFs execute: `swapBack` (`SwapHostPaintContext`), `PaintTreeAccess::IsCurrent(host)`, and `~TextLayoutPaintScope()` (`TextLayoutCacheAccess::EndPaint`).
  - **Fix**: Guard `CaptureRemovedChild` and `RenderSnapshotBody` with `NativeHostCall` (or a host lifetime token) so unwind and post-paint code never touch a destroyed `host`.

- [ ] **Medium (tracked as High #8) — `TakeChildrenOffHost` / `ReleaseHostChanges` / `TakeStraysOffTheirHosts` can leave descendants with dangling `_host` pointers** (`e19e8a4d9`, High confidence)
  - **Location**: `src/Controls/DxUi.cpp:5021-5139`
  - **Root cause & impact**: (1) `TakeChildrenOffHost` (L5032) and `ReleaseHostChanges` `walk->held` (L5116) check `if (AssignAccess::Host(*child))` instead of `== &host`, skipping recursion under children already moved to another host (same gap for `t_runningAttach`/`g_hostMoves`/`g_pagesInHand`). (2) Forward index loops (L5027, L5072) invoke virtual `PropagateHost(nullptr)` directly, skipping shifted siblings if a callback compacts or removes an earlier sibling.
  - **Fix**: Compare `AssignAccess::Host(*child) == &host` (recursing into `TakeChildrenOffHost` otherwise), and snapshot children + `std::weak_ptr<int>` lifetime tokens before iterating (matching `ForEachPanelChildCallback`).
  - **Related**: [`F2` and `F20`](https://github.com/RedSalamanders/DxUi/blob/main/Specs/Plans/WIP/OlderFaultsFollowUp_2026-12-23.md) (host changes; an override that keeps a detach). It needs a host destroyed while a move is running, plus a `PropagateHost` override that keeps the call or a callback that moves a sibling.

#### Priority 3 — Other Medium & Low Severity Hardening

- [ ] **Medium DX-M1 — Inverted/truncated YAML block sequence `source` ranges (`first > last`) on same-line comments/trailing whitespace** (`e19e8a4d9`)
  - **Location**: `src/Controls/DxUi.YamlMetadata.cpp:175-186`, `:318-324`
  - **Fix**: Only rewind `end.last` to its line start when `lineStart >= cursor.scanned && lineStart >= (*ranges)[seq].first`, and clamp `(*ranges)[node].last = (std::max)((*ranges)[node].first, cursor.last)`.
- [ ] **Low (tracked as DX-M2) — GPU bitmap (up to 16 MiB) + `ID2D1DeviceContext` kept until the next layout pass when `Panel::TakeChild()` refuses removal after `CaptureRemovedChild()`** (`e19e8a4d9`)
  - **Locations**: `src/Controls/DxUi.Controls.cpp:1774-1788`, `src/Controls/DxUi.PanelLayoutGlide.cpp:258-333`
  - **Severity**: Low, not a leak. The panel's next layout pass drops the picture of a child it still shows (`DxUi.PanelLayoutGlide.cpp:444-463`). Only an idle panel with no later pass keeps the memory.
  - **Fix**: Drop the newly captured pending `Picture` (and release `pictureContext` if `pictures.empty()`) whenever `TakeChild` refuses removal or fails to find `requested` after `CaptureRemovedChild`.
- [ ] **Medium DX-M3 — `EmbeddedHost::Prepare()` omits `_host._tooltipLayer.OnHostDpiChanged(_host)` on DPI change** (`e19e8a4d9`)
  - **Location**: `src/Rendering/Embedded.cpp:1147-1168`
  - **Fix**: Call `_host._tooltipLayer.OnHostDpiChanged(_host)` inside `if (dpiChanged)` (and notify schedule change if a fade was active).
- [ ] **Medium DX-M4 — High-Contrast color mixing leaks in `ResolveComboBoxVisualStyle()` when `theme.highContrast && !hovered`** (`e19e8a4d9`, `c6314323d`)
  - **Location**: `src/Controls/DxUi.Theme.cpp:1053-1124`
  - **Fix**: Gate `buttonPressedFill`/`buttonHotFill`/`BlendColor` on `!theme.highContrast` instead of `!highContrastHover`, and use `focused ? theme.focusStroke : theme.inputBorder` unconditionally in High Contrast `ComboBoxVariant::Modern`.
  - **Related**: [`F8`](https://github.com/RedSalamanders/DxUi/blob/main/Specs/Plans/WIP/OlderFaultsFollowUp_2026-12-23.md) (a disabled box takes the hot fill, in the same function). The existing test `TestHighContrastHoveredFieldAgainstFocusedOne` records the disabled look.
- [ ] **Medium DX-M5 — `Expander::OnMouseDown` captures & sticks `_pressed = true` if focus callback disables/hides/detaches it** (`e19e8a4d9`)
  - **Location**: `src/Controls/DxUi.Expander.cpp:785-795`
  - **Fix**: Check `if (GetHost() != &host || !IsControlEffectivelyInteractive(host.GetRoot(), this)) return true;` immediately after `FocusControlAndSurvive`.
- [ ] **Medium DX-M6 — `MenuPaintLabel` & `ParseMenuLabel` marked `noexcept` despite fallible `std::wstring` allocation** (`e19e8a4d9`)
  - **Location**: `src/Controls/DxUi.Menu.cpp:355-412`
  - **Fix**: Catch `std::bad_alloc` and route to `Failure::FailAllocation()`, or remove `noexcept` where callers already handle `std::bad_alloc`.
- [ ] **Medium DX-M7 — `Tree` drag/capture state machine still aborts left-drag on right-button release and sticks on externally lost capture** (`e19e8a4d9`, `c6314323d`)
  - **Location**: `src/Controls/DxUi.Tree.cpp:3217-3224`, `:3767-3772`
  - **Fix**: Port `Grid`/`TabControl`'s `MK_LBUTTON` + `CaptureCarriesGestureOf` guards into `Tree::OnMouseMove` and `Tree::OnMouseUp`.
  - **Related**: [`F21`](https://github.com/RedSalamanders/DxUi/blob/main/Specs/Plans/WIP/OlderFaultsFollowUp_2026-12-23.md) logs the lost-capture half for the `Tree` and five other controls. The right-button half is new here: the input specification says a second button's release does not end the drag.
- [ ] **Medium DX-M8 — Non-ASCII `wchar_t` narrowing truncation in `SvgLength` & `SvgViewBoxSize`** (`e19e8a4d9`)
  - **Location**: `src/Controls/DxUi.RichImage.cpp:390-435`
  - **Fix**: Reject any `wchar_t unit > 0x7Fu` before casting to `char`.
- [ ] **Low #9 — `RowPlaceGlide::Start()` leaves `IsGliding() == true` when `progress.Retarget()` snaps immediately to rest** (`c6314323d`, on `ej/dxui-motion-polish-20261226`)
  - **Location**: `src/Controls/DxUi.RowPlaceGlide.h:135-141`
  - **Fix**: Add `if (progress.IsAtRest()) Land();` at the end of `Start()`, and guard `RequestMotionTicks(host)` on `IsGliding()`.
- [ ] **Low #10 — Latent `MoveSliderThumb` `std::clamp` UB, `RichTextEditor::OnMouseDown` O(E) scan, and `validReferences` duplicate/empty keys** (`e19e8a4d9`)
  - **Locations**: `src/Controls/DxUi.Menu.cpp:1989-1995`, `src/Controls/DxUi.RichTextEditor.cpp:1865-1875`, `:8798-8812`
  - **Fix**: Use `(std::max)(0.0f, targetPosition)` for `maxPosition`; restrict `OnMouseDown` object hit-testing to viewport-overlapping elements; enforce non-empty strictly increasing keys in `validReferences`.

- **Regression tests**:
  - `Tests/Controls/Controls.Tests.UnseenMotion.cpp` & `Tests/Controls/Controls.Tests.LayoutTransition.cpp`: host destruction inside `RenderInitialFrameForShow`, `CaptureRemovedChild`, and refused `TakeChild` bitmap cleanup.
  - `Tests/Controls/DxUi.Tests.Controls.cpp` & `Tests/Controls/Controls.Tests.TreeAsyncRows.h`: tab removal in `PreparePageChange`, sibling compaction in `PropagateHost(nullptr)`, `Expander::OnMouseUp`/`Tick`/`OnMouseDown`, `Grid`/`Tree` `AdvanceRowAvailability` & `NotifyRowStatesChanged`, `Tree` right-click/lost-capture parity.
  - `Tests/Controls/Controls.Tests.RichSemanticDocument.cpp`: YAML `a:\n  - "" # comment` and `- "x" # c` source ranges.
  - `Tests/Controls/DxUi.Tests.ComboBox.cpp` & `Tests/Controls/Controls.Tests.Direct2DAlone.cpp`: High-Contrast ComboBox and `EmbeddedHost` DPI tooltip sync.
- **Validation**: `.\format.ps1 -Check`, `.\validate.ps1`, and `.\Test-Changes.ps1 -Mode PrePush` (including **ASan Debug** to prove all UAF fixes).

---

## Wave 2 (P1): `ENABLE_TESTS` & Packaging Integrity

### Wave 2A — `RedMonitor`

- **Base ref**: `origin/main` `cb189cb`
- **Suggested branch**: `ej/enable-tests-odr-and-packaging-20261226`

- [ ] **Medium (tracked as High #4) — C++ ODR UB & broken `SettingsStore` test sandbox in all 4 console test binaries under default Release builds** (`cb189cb`, `#210`, High confidence)
  - **Locations**: `support/RedMonitorSupport.vcxproj:14`, `Tests/*/*.vcxproj`, `support/Helpers.h:1779-1890`, `support/LocalFileTransaction.h:266-355`, `support/SettingsStore.cpp:5622-5639`, `build.ps1:104-116`
  - **Root cause & impact**: `./build.ps1 -Platform x64|ARM64 -Configuration Release` builds `RedMonitorSupport.lib` without `ENABLE_TESTS`, then links all 4 console test `.vcxproj`s (which unconditionally define `ENABLE_TESTS`) against it. Inline functions in `Helpers.h` and `LocalFileTransaction.h` diverge across TUs (ODR UB), and `SettingsStore.cpp` omits `REDMONITOR_TEST_ROOT` redirection and test hooks.
  - **Severity**: Medium, not High. Only the console test programs are affected, not the shipped application. `test.ps1` builds Release with `-ViewerTests true`, which defines `ENABLE_TESTS` consistently. The risk is a person or script running the test programs of a default Release build, which can then touch the real user settings.
  - **Fix**: Add a dedicated `RedMonitorSupportTests.vcxproj` (own `IntDir`/`TargetName`, `ENABLE_TESTS` always defined) referenced by all 4 console test projects and remove the duplicate `PerfJsonl.cpp` compile hack — OR force Release without `-ViewerTests true` to imply `-ProductionOnly` and skip console test binaries.
  - **Verify**: Run `./build.ps1 -Platform x64 -Configuration Release` and execute `SettingsContractTests.exe --settings-cold-recovery-self-test` verifying `REDMONITOR_TEST_ROOT` isolation and zero touches to real `%LOCALAPPDATA%\RedMonitor`.

- [ ] **Medium RM-M1 — False-green `LOCALAPPDATA` isolation check in `package.ps1`** (`cb189cb`)
  - **Location**: `package.ps1:165-190`
  - **Root cause**: `SHGetKnownFolderPath(FOLDERID_LocalAppData)` ignores `$env:LOCALAPPDATA`, so asserting `$smokeLocalAppData` stays empty is a no-op.
  - **Fix**: Snapshot file paths and timestamps under `[Environment]::GetFolderPath('LocalApplicationData')\RedMonitor` before and after `--runtime-contract`, `--help`, and all 13 refused switches; fail if any entry is added or modified.

- [ ] **Medium RM-M2 — `test.ps1` silently violates `-SkipBuild` and overwrites `.build/<Platform>/Release`** (`cb189cb`)
  - **Location**: `test.ps1:78-110`
  - **Fix**: When `-SkipBuild` is passed with both a viewer-test suite (`Regression`/`LiveEtw`) and `ContainedInstallation` in `Release`, fail closed with an explicit error stating they require separate builds.

- [ ] **Low #8 — `IsRuntimeMonitorDiagnosticsEnabled()` 8-wchar buffer truncates and caches `>= 8`-char values as disabled** (`cb189cb`)
  - **Location**: `support/Helpers.h:1634-1657`
  - **Fix**: Treat `chars >= _countof(value)` as enabled before caching.

- **Validation**: `.\format.ps1 -Check`, `.\validate.ps1`, `.\Test-Changes.ps1 -Mode PrePush`, `.\package.ps1`.

---

### Wave 2B — `RedPrism`

- **Base ref**: `origin/main` `927f0dcd` (then rebase dirty `ej/follow-windows-animation-20261225`)
- **Suggested branch**: `ej/enable-tests-packaging-hardening-20261226`

- [ ] **High #5 — `package.ps1` fails to test `!ENABLE_TESTS` gating for `--crash-probe-worker`/`--crash-probe-dxui` AND can hang indefinitely in a hidden `MessageBoxW`** (`927f0dcd`, `#153`, High confidence)
  - **Locations**: `package.ps1:309-328`, `RedPrism/Main.cpp:197-226`, `:333-348`, `RedPrism/CommandLine.h:548-561`
  - **Root cause & impact**: `RedPrismParseCommandLine` runs before `#if !defined(ENABLE_TESTS)` refusal and rejects bare `--crash-probe-worker`/`--crash-probe-dxui` in all builds, calling `EmitCommandLineText(..., error=true, quiet=false)`. `EmitCommandLineText` checks only `STD_OUTPUT_HANDLE`; in console-less automation with only stderr redirected, `AttachConsole` fails and line 225 blocks forever on a hidden modal `MessageBoxW`.
  - **Fix**: Under `#if !defined(ENABLE_TESTS)`, reject gated switch tokens before `--help`/`--version` and before `RedPrismParseCommandLine` (exit `2`, write to `STD_ERROR_HANDLE`, never `MessageBoxW`). Use `STD_ERROR_HANDLE` in `EmitCommandLineText` when `error == true`. In `package.ps1`, test valid `--crash-probe "<dir>" --crash-probe-worker` and `--crash-probe "<dir>" --crash-probe-dxui`, redirect both stdout and stderr, and use a bounded wait timeout (e.g., 15 s).

- [ ] **Medium RP-M1 — False-green `LOCALAPPDATA` isolation check in `package.ps1`** (`927f0dcd`)
  - **Location**: `package.ps1:288-298`
  - **Root cause**: `SettingsStore::LocalAppDataFolder()` calls `SHGetFolderPathW(CSIDL_LOCAL_APPDATA)`, ignoring `$env:LOCALAPPDATA`.
  - **Fix**: Snapshot `[Environment]::GetFolderPath('LocalApplicationData')\RedPrism` before and after `--help`, all refused switches, and `--capture`/`--screenshot`.

- [ ] **Medium RPD-M2 — Dirty `ej/follow-windows-animation-20261225` conflicts with `origin/main` (`927f0dcd`) and adds ungated test accessor**
  - **Locations**: `RedPrism/ApplicationSettings.cpp:598-629`, `RedPrism/ChromeHost.h:672-675`
  - **Fix**: Rebase onto `927f0dcd`, keep the new assertions inside the function-level `#if defined(ENABLE_TESTS)` of `RunProductHardeningSelfTest`, and gate `ChromeHost::ThemeReducesMotion()` behind `#if defined(ENABLE_TESTS)`.

- [ ] **Low #7 — Production Release exits `0` on gated switches combined with `--help` or `--version`** (`927f0dcd`)
  - **Location**: `RedPrism/Main.cpp:318-348`
  - **Fix**: Covered by High #5's pre-parse `!ENABLE_TESTS` refusal check running before `--help`/`--version`.

- **Validation**: `.\format.ps1 -Check`, `.\validate.ps1`, `.\Test-Changes.ps1 -Mode PrePush`, `.\package.ps1` (test both interactive shell and detached/console-less PowerShell invocation).

---

### Wave 2C — `RedXe`

- **Base ref**: `origin/main` `475907e` (slice 4 merged by PR #245)
- **Suggested branch**: `ej/enable-tests-and-gpu-hardening-20261226`

- [ ] **Medium RX-M1 — Shipped `Plugins/WeatherLocation.exe` leaks all 6 `--test-*` switches and synthetic coordinates into Production Release** (`a37414a`, `91573b2`)
  - **Location**: `Plugins/WeatherLocation/Main.cpp:95-156`, `Build/Package.psm1:20`, `:147`
  - **Fix**: Wrap `TestProvider`, `ReadTestPosition`, `--test-wait`, and `--test-*` dispatch in `#if defined(ENABLE_TESTS)`; reject any `argc != 1` in Production Release with non-zero exit code. Add Production Release refusal checks in `Build/Package.psm1` for `--test-result` and `--test-wait`.

- [ ] **Medium RX-M2 — Shipped `Plugins/AVControlBroker.exe` compiles and honors the full synthetic test fixture in Production Release** (`a37414a`, `475907e`)
  - **Location**: `Plugins/AVControl/BrokerMain.cpp:33-232`, `:290-294`
  - **Fix**: Wrap `InitializeFixture`, `FixtureCommand`, and `synthetic` handling in `#if defined(ENABLE_TESTS)`; reject `shared->synthetic != 0` with exit code `6` in Production Release.

- [ ] **Medium RX-M3 — `RedXeGpuSampleProcesses` re-runs full adapter/sensor enumeration every second on any unenumerated PDH LUID** (`91573b2`, `#244`)
  - **Location**: `Plugins/SystemData/GpuQuery.cpp:917-925`
  - **Fix**: Track a bounded array (`std::array<uint64_t, 32>`) of LUIDs already checked by a refresh (cleared on explicit `gpu.adapter` samples or a 30–60 s cooldown). Add a regression test in `Tests/SystemDataTests/SystemData.Tests.ProcessQuery.cpp`.

- [ ] **Medium RX-M4 — `CameraMediaSource::Source::Start()` rollback leaves orphaned `MEStreamStarted`/`MENewStream` events queued on failure** (`475907e`, PR #245)
  - **Location**: `Plugins/AVControl/Camera/CameraMediaSource.cpp:207-247`, `:488-504`
  - **Fix**: Split `Stream::StartResources(type)` (allocator + `_provider->Start()` + `_state = RUNNING`) from `Stream::PublishStarted(time)` so `MEStreamStarted` is not queued before `MENewStream`/`MESourceStarted` succeed (and keep `_everStarted` consistent if `MENewStream` already queued). Add fault-injection coverage in `Tests/AVControlTests/AVControl.Tests.CameraMedia.cpp`.

- [ ] **Low #5 — Incomplete `#if defined(ENABLE_TESTS)` guards in `LogiconMonitor.cpp` and `HostActions.cpp`** (`a37414a`)
  - **Locations**: `Plugins/Logicon/LogiconMonitor.cpp:548-557`, `:731`; `RedXe/HostActions.cpp:102`, `:119`, `:139`, `:150`, `:161`, `:176`, `:240`, `:311`, `:335`, `:1724`
  - **Fix**: Gate `LogiconMonitor.cpp` references with `#if defined(ENABLE_TESTS)` and update `HostActions.cpp` guards to `#if defined(ENABLE_TESTS) && defined(REDXE_HOST_PLUGIN_TESTS)`.

- [ ] **Low #6 — `Build/Package.psm1` `Get-RedXePeExports` bounds/RawSize/ordinal gaps & missing `AVControlCamera.dll`** (`a37414a`)
  - **Location**: `Build/Package.psm1:455-542`
  - **Fix**: Require `$sizeOfOptionalHeader -ge 120` when reading data directory 0, enforce `($Rva - $section.VirtualAddress) -lt $section.RawSize`, verify `NumberOfFunctions -eq NumberOfNames`, and add `AVControlCamera.dll` (`DllGetClassObject`, `DllCanUnloadNow`) to `Assert-RedXeProductionPluginExports`. Add synthetic PE cases in `Tests/BuildProcessTests/PackagingTests.ps1`.

- **Validation**: `.\format.ps1 -Check`, `.\validate.ps1`, `.\Test-Changes.ps1 -Mode PrePush` (including `PackagingTests.ps1`), `.\package.ps1`.

---

## Wave 3: Ecosystem Closeout (`RedHome`)

- [ ] After Waves 0–2 merge and pass native CI, update [EnableTestsProductionSeparation_2026-12-24.md](EnableTestsProductionSeparation_2026-12-24.md) with the `RedMonitor`, `RedPrism`, and `RedXe` follow-up hardening fixes.
- [ ] Add a shared note in `.agents/skills/test-evidence/SKILL.md` warning against relying on `$env:LOCALAPPDATA` overrides when code resolves Known Folders via `SHGetKnownFolderPath`/`SHGetFolderPathW`.
- [ ] Coordinate `DxUi` consumer pin bumps under [DxUiAdoption_2026-12-15.md](DxUiAdoption_2026-12-15.md) once Wave 1A lands on `DxUi` `main` and qualifies.
- [ ] Move this plan to `Specs/Plans/Done/` and remove its bullet from `Specs/Plans/WIP/README.md` only when every checkbox above is closed with linked PR/CI evidence.
- [ ] Run `pwsh -NoProfile -File .\validate.ps1 -CheckSiblings`.
