# RedXe (`../RedXe`)

- **Repository**: `RedSalamanders/RedXe` (`versionBase: 1.0`, Winget: `RedSalamanders.RedXe`, alias `RedXe`)
- **Authoritative sibling docs**: [AGENTS.md](../../RedXe/AGENTS.md), [Specs/README.md](../../RedXe/Specs/README.md), [README.md](../../RedXe/README.md), [Active WIP](../../RedXe/Specs/Plans/WIP/README.md)

## Overview & Architecture

Per-monitor-v2 DPI Win32 + Direct3D 11 dashboard foundation for **XENEON EDGE** (screen-edge app-bar dock, multi-page placement grid, DirectWrite `FluentIcons.h` host chrome with zero GDI/chrome HWNDs):

- **Host Core (`RedXe/`)**: `Application` owns the HWND, `isolateXeneonDisplay` borderless topmost tool-window chrome, and suspends idle-loop rendering on window visibility, minimize, DWM cloak, suspend and display power changes. `Renderer` owns the D3D11 device, flip swap chain, WARP fallback and device-loss recovery. `DashboardHost` schedules the widget grid. `PluginHost` owns process-scoped modules, providers, acquisition/network/launch/device-lane workers and the JSONL logger. `PluginManager` owns per-page COM instances and shows a placeholder for a failed widget. Other services include `SettingsStore` and `SettingsWatcher` (`yyjson`), `TrayIcon` and `CrashHandler`. [Windowing contract](../../RedXe/Specs/UI/UI_Windowing.md)
- Crash reports stay local. Healthy startup claims the pending notice once and retains the newest ten owned dump and call-stack pairs alongside legacy reports. [Crash contract](../../RedXe/Specs/Core/Core_CrashHandling.md)
- **COM Plugin ABI (`Common/PlugInterfaces/`)**: `sizeof`/`offsetof`-pinned interfaces (`Factory.h`, `Host.h`, `Widget.h`, `Data.h`, `Service.h`, `Action.h`). GPU widgets allocate/rasterize only in `OnDeviceCreated`, `OnTargetSizeChanged`, or `IRedXePreparedGpuWidget::Prepare`; `Render` is strictly allocation-free.
- **Bundled Plugins (`Plugins/`)**:
  - `MatrixRain` (default low-resource D3D11 rain), `RotatingTriangle`, `GdiOrbit` (opt-in child-HWND GDI example), `5H4D3R5` (14 build-time HLSL shaders/atmosphere).
  - `ProcessViewer` (`15` widgets): `10` core System Data meters/tables, dynamic `1..6` column `builtin.process-monitor` (app-barrier parent/child rollup, click-to-expand, `[CPU]`/`[MEM]` header sort pills, viewport-scoped appear/exit highlights, `288 KiB` capped page-switch cache), and `4` continuous logarithmic-time trace widgets (`builtin.cpu-graph`, `builtin.memory-graph`, `builtin.cpu-power-graph`, `builtin.network-graph` with `k = 6.0 s` log time grid, colored notched darts, header legends, and separate `RX`/`TX` curves) shipping on a default `Telemetry` page after `System` (powered by `SystemData`'s `24` datasets including multi-device EMI/PDH `cpu.power`).
  - `Launcher`: `DxUi`/GPU shortcut launcher supporting key sequences (`wait:<ms>` + `@<window>`), mouse, and plugin actions.
  - `Weather`: GPU weather widget with host-owned network lane.
  - `AVControl`: `DxUi` retained controls + isolated audio/camera helper + virtual camera.
  - `Logicon`: Headless MX Creative Console keypad/dialpad HID++ & Raw Input service + Debug monitor tile.
  - `Actions/Zoom`: No-SDK `zoom.action.dll` (`zoom.open` / `zoom.join` web links + 11 customizable keystroke/focus meeting actions such as `zoom.mute` / `zoom.video` / `zoom.raiseHand` over host `system.window.focus` / `keys.press`).

## Repository-Specific Rules & Skills

- **Skills (`../../RedXe/.agents/skills/`)**: Repo-specific skill `plugin-development` (shared skills `spec-workflow`, `d3d11-win32-host`, `performance-resources`, `modern-cpp-windows`, `wil-raii`, `yyjson`, `test-evidence`, `crash-dumps`, `file-io-safety`, `app-settings`, `native-build` live in `RedHome/.agents/skills/`).
- **Aligned Catalogs**:
  - Adding or changing CLI switches requires updating `RedXe/CommandLine.h`, `docs/usage.md` and `Specs/UI/UI_Windowing.md` together. `SettingsTests` enforces parity.
  - Adding/removing bundled widgets/services requires updating `RedXe/BundledPlugins.h`, `Specs/SettingsStore.schema.json`, Debug & Release `Settings/*.json` templates, plugin contract, and `docs/plugins/<widget>.md`.
  - Unusable optional host and dock preferences take their defaults. Additive members in those objects survive guarded widget and dock writes. The product contract owns version, layout and plugin validation. [Settings contract](../../RedXe/Specs/Core/Core_Settings.md)
  - Startup recovery backs up the invalid file version it read and preserves a competing edit or creation. [Cold load and recovery](../../RedXe/Specs/Core/Core_Settings.md#cold-load-and-recovery)
  - Native notice labels use the UTF-8 resource table. Live settings errors pass their authored location and diagnostic detail to the resource-backed layout. [Windowing contract](../../RedXe/Specs/UI/UI_Windowing.md)
- **Deterministic Captures**: Use `RedXe.exe --capture <png> --page <id> --widget <ordinal>` on Debug builds.
- Use `performance-paired.ps1` or the manual benchmark workflow for native x64 Release offscreen WARP AV evidence. The physical XENEON runtime collector keeps its display requirements. [Performance contract](../../RedXe/Specs/Core/Core_PerformanceAndResources.md)

## Key Commands

The pinned engine runs scoped testing. RedXe's manifest maps suites and profiles, and native reports retain each
suite's exit and capability skips. See the [build and validation contract](../../RedXe/Specs/Build/Build_Process.md#scoped-iteration-and-qualification).

```powershell
Set-Location ..\RedXe
.\build.ps1
.\Test-Changes.ps1 -Explain
.\test.ps1
.\test.ps1 -Full
.\validate-skills.ps1
.\validate-specs.ps1
.\package.ps1 -Platform x64
```

Return to [Index.md](Index.md).
