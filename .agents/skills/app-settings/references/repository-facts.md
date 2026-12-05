# Application settings: repository facts

Product-specific facts only. Common rules are in [SKILL.md](../SKILL.md). A fact marked H-15 is today's behavior where it differs from the D19 rules in `SKILL.md`; it changes with that register row.

## Where each application keeps its settings

| Repository | Contract and schema | Store | Watcher | Files |
| --- | --- | --- | --- | --- |
| RedXe | [Specs/Core/Core_Settings.md](../../../../../RedXe/Specs/Core/Core_Settings.md), [Specs/SettingsStore.schema.json](../../../../../RedXe/Specs/SettingsStore.schema.json); performance in [Core_PerformanceAndResources.md](../../../../../RedXe/Specs/Core/Core_PerformanceAndResources.md) | `RedXe/Settings.cpp` (and `RedXe/SettingsV4.cpp`); templates in `Settings/` | `RedXe/SettingsWatcher.cpp` | `RedXe.settings.json`, `RedXe-debug.settings.json` |
| RedPrism | [Specs/Core/Core_Settings.md](../../../../../RedPrism/Specs/Core/Core_Settings.md), [Specs/SettingsStore.schema.json](../../../../../RedPrism/Specs/SettingsStore.schema.json) | `Common/SettingsStore.*`; the application side `RedPrism/ApplicationSettings.cpp`; the startup load `RedPrism/Main.cpp` | In `RedPrism/ApplicationSettings.cpp` | `RedPrism.settings.json`, `RedPrism-debug.settings.json` under `%LocalAppData%\RedPrism` |
| RedTilde | [Specs/Core/Core_Settings.md](../../../../../RedTilde/Specs/Core/Core_Settings.md), root [SettingsStore.schema.json](../../../../../RedTilde/SettingsStore.schema.json) | `Common/Settings.cpp` | `SettingsWatcher` in `Common/Settings.cpp` | `RedTilde.settings.json` and `RedTilde-debug.settings.json` |
| RedSalamander | [Specs/Core/Core_Settings.md](../../../../../RedSalamander/Specs/Core/Core_Settings.md), [Specs/SettingsStore.schema.json](../../../../../RedSalamander/Specs/SettingsStore.schema.json) | `Common/Common/SettingsStore.cpp` | `RedSalamander/SettingsHotReload.cpp` | `RedSalamander.settings.json`, `RedSalamander-debug.settings.json` |
| RedMonitor | [Specs/Core/Core_Settings.md](../../../../../RedMonitor/Specs/Core/Core_Settings.md), [Specs/SettingsStore.schema.json](../../../../../RedMonitor/Specs/SettingsStore.schema.json) | `support/SettingsStore.cpp`, imported from RedSalamander's store (its contract calls the broad settings and theme types migration debt) | `src/SettingsWatcher.cpp` | `RedMonitor.settings.json` and `RedMonitor-debug.settings.json` under `%LOCALAPPDATA%\RedMonitor\Settings`. The viewer copies compatible legacy data when the canonical profile is absent and exposes **File > Open Settings File**. |
| DxUi | None: settings are consumer-owned | None | None | None |

Preferences pages in RedSalamander (dirty tracking, Apply/OK persistence, Cancel semantics, schema metadata): the repository-local [build-preferences-pages](../../../../../RedSalamander/AGENTS.md#skills-reference) skill.

## RedXe

Read the settings contract, the performance contract, and the canonical schema before changing behavior. Current document versions, field ranges, filenames and migration rules belong there and in the parser/templates. Use `yyjson` with WIL RAII for document/string and file/event ownership, keep UI delivery on `Application`'s thread, and apply `plugin-development` when settings recreate widgets.

- Keep `Settings/`, schema, parser, normative settings spec and Settings tests aligned. Never publish a setting the running application cannot apply.
- Follow [category-aware template coverage](../../../../../RedXe/Specs/Core/Core_Settings.md#selection-storage-and-deployed-defaults) using `RedXe/BundledPlugins.h`. Ordinary widgets appear in both templates, opt-in widgets in neither, Debug-only widgets only in Debug, and services in both without requiring a placed widget. Do not add forbidden examples to satisfy a blanket checklist.
- Optional host and dock preferences fall back individually. Unknown root and `dock` members survive widget persist and dock edits, whereas page and active plugin objects validate as closed sets. Retired plugin/service members (e.g., `builtin.zoom`) are accepted and ignored with a warning without rewriting the file; forbidden legacy keys (`layout`, `areas`, `arrangeAlong`, `sizeRatio`, nested `settings`, `override`) are rejected with a JSON-path diagnostic. Validate version, required layout, duplicate members, and finite numeric fields (`RX-07`) through the owning contract. Preserve the source document, comments and BOM. A no-op persist leaves the file untouched.
- Host persist merges a subset into the current instance and validates the complete result. Do not replace unspecified members or rewrite authored syntax into the internal layout model. Persist only against the accepted file identity while holding the contract's write-exclusion guard; record identity through the committed handle. A conflict/deferred write keeps the runtime patch and external bytes intact, with the bounded notice policy.
- Cold recovery backs up malformed JSON and installs the matching template against a vacant settings name. Readable incompatible v3/v4 and oversized profiles stay untouched at their path on disk while RedXe uses the deployed v5 template in memory. Invalid live edits preserve the edited file and last valid runtime state. Explicit portable settings follow their own fallback rules.
- Hidden self-tests parse deployed templates and keep writes in memory; they never touch normal user settings or initialize its diagnostic log directory.
- Watch the directory and block on stop/change events. The worker only coalesces and posts notification; parsing, widget changes, HWNDs and Direct3D remain on the owner thread. Stop/join the watcher before its target disappears.
- Acknowledge before reading and deduplicate accepted/rejected stamps. Preserve move/size and minimized-window deferral/replay, the active page when it survives, and the rule that live reload never writes the watched file.
- Apply valid changes to the running window, including dock-kind transitions. Reconfigure transactionally and roll back on apply failure. Suppress collect/persist side effects while adopting an external load.
- Use `Test-Changes.ps1 -Explain` and affected suites while editing; PrePush/Full and the owning domain contract determine final qualification. Cover invalid load, external conflict, unchanged writes, deferred replay and rollback with independent file/runtime assertions. Live foreground acceptance requires agreement to the time; hidden WARP and metadata checks do not establish that gate.

## RedPrism

- One JSON object carries an integer `schema` of 1 or greater for compatibility. Debug uses `RedPrism-debug.settings.json` and Release uses `RedPrism.settings.json`.
- If the selected canonical file is absent at cold start, copy the matching legacy `settings.debug.json` or `settings.json` bytes to the vacant destination using guarded publication. Preserve the legacy profile and give an existing canonical file precedence.
- Adding a setting: a field in `AppSettings` with its default, a `Parse` branch that validates or clamps it (an unusable value takes the default, never the whole document), a `Serialize` `put`, a row in the spec's field table, an `IoTests` `settings.*` case for the field and its fallback, and the application side (`ApplySettings` for a live setting, the start-only path for the rest). Unknown fields must keep surviving a save.
- Cold load backs up malformed JSON before guarded template replacement. Readable incompatible settings stay at their path, use defaults in memory and withhold save authority. A live load keeps the file and last-good settings on malformed, incompatible or missing input.
- The settings worker waits on directory changes and its stop event. It coalesces changes over a 250 ms quiet interval and posts to the owning window. The UI thread checks the file version, parses and applies. Shutdown joins the worker before closing the window.
- A guarded save records its published version so the worker's notification does not trigger a redundant reload. `SettingsStore::SaveAccepted` stages and flushes an owned sibling, then checks the accepted destination version before publishing.
- `--self-test`, `--screenshot`, `--demo`, `--bench` and `--crash-probe` isolate the user's settings. The WARP self-test edits its own profile. `IoTests.exe --guarded-settings-output` directly exercises the guarded settings cases.
- Use `yyjson` with WIL document ownership (`yyjson_mut_obj_put` replaces a key; `yyjson_doc_mut_copy` keeps the rest).

## RedTilde

- Settings have field-level fallback and atomic persistence; errors leave editing available. Apply changes live and honor high contrast.
- Read finite JSON5 with a BOM. The cold loader migrates the legacy text document when the selected JSON file is absent. The watcher coalesces changes for the UI thread, and saves preserve unknown members. Tests use the isolated `--data-dir`.
- Verify invalid settings separately from the dump, the pending marker, and the ordinary restart ([crash-dumps](../../crash-dumps/SKILL.md)).

## RedSalamander

- The watcher thread waits on the directory change and its stop event, coalesces, and posts the change to the window with `PostMessagePayload` (`WndMsg::kSettingsFileChanged`); the UI thread parses and applies.
- The selected canonical profile takes precedence. Cold startup can load the matching major/minor versioned Release profile when the canonical file is absent. A missing Debug profile checks the canonical Release file before the versioned fallback. A first save uses create-only publication and preserves the legacy source. **Preferences > Advanced** opens the main profile. The independent viewer opens its own profile through **File > Open Settings File**.
- An existing-profile save binds the accepted revision, records `.save-pending` before displacing the exact held file, and publishes only into a vacant name. Cold startup verifies the recorded recovery sibling and restores it only into a vacant canonical name. Competing canonical bytes and any retained recovery sibling stay available. [Settings contract](../../../../../RedSalamander/Specs/Core/Core_Settings.md#interrupted-save-recovery)

## RedMonitor

- The worker watches the canonical profile's directory and its parent, then posts a coalesced notification. The UI thread reads the changed file with the no-recovery loader. Stop and join the watcher before shutdown saves or window destruction.
- Accepted edits apply to viewer preferences. Language and saved window placement take effect on the next start. Legacy fallback discovery belongs to startup.
- A readable incompatible profile keeps its name and falls back in memory. A successful guarded backup of malformed canonical JSON allows a create-only defaults template. The approved explicit replacement path handles a retained source.
