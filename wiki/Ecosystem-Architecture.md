# Ecosystem Architecture Comparison

All RedSalamanders products target modern Windows (Windows 11 22000.2600+; `RedXe` also supports Windows 10) using Visual Studio 2026 (`v145`, MSVC `14.52.x`), Windows SDK `10.0.26100`, `stdcpplatest`, Unicode UTF-16 Win32 APIs, and WIL RAII.

## Product Matrix

| Dimension | [RedSalamander](RedSalamander.md) | [RedXe](RedXe.md) | [RedPrism](RedPrism.md) | [RedTilde](RedTilde.md) | [RedMonitor](RedMonitor.md) | [DxUi](DxUi.md) |
| --- | --- | --- | --- | --- | --- | --- |
| **Sibling path (from `RedHome`)** | `../RedSalamander` | `../RedXe` | `../RedPrism` | `../RedTilde` | `../RedMonitor` | `../DxUi` |
| **Version base** | `7.0` | `1.0` | `0.1` | `1.0` | `0.1` | `0.1` (Static SDK) |
| **Primary domain** | Dual-pane file manager & VFS/viewers | XENEON EDGE widget dashboard & services | GPU/CPU raster layer editor (`.prism`) | Native Markdown editor (Compose/Source/Split) | ETW/TraceLogging diagnostics viewer & single-header `Client.h` producer SDK | Retained DirectX control & RichText library |
| **Graphics stack** | D3D11 + D2D + DirectWrite + DXGI | D3D11 flip swap chain + DirectWrite glyph atlas | D3D11 + build-time HLSL + compute (`BrushCoverage.hlsl`) + D2D/DWrite | DxUi `WindowHost`/controls + Direct2D + DirectWrite | D3D11 + D2D + DirectWrite with pinned `DxUi` controls | Borrowed-device `EmbeddedHost` + standalone `WindowHost` |
| **DxUi integration** | Pinned `DxUi.lib` (API 6, shared failure-host bridge + 8 plugins) | Pinned `DxUi.lib` (API 6, EXE and `AVControl` module) | Pinned `DxUi.lib` (API 6, full `ChromeHost` shell) | Pinned `DxUi.lib` (API 6, `RichTextEditor` + shell) | Pinned `DxUi.lib` (API 6, toolbar and status hosts) | Canonical producer (`src/DxUi.vcxproj`) |
| **Plugin ABI** | COM-style `RedSalamanderCreate` (`IFileSystem`, `IViewer`, `IHost`) | Strict COM (`sizeof`/`offsetof`-pinned `Widget.h`, `Service.h`, `Action.h`) | None (monolithic `RedPrism.exe`; future ABI COM/POD only) | None (monolithic `RedTilde.exe`) | None (standalone `RedMonitor.exe`; consumers vendor only the hash-pinned `Client.h`) | Static `.lib` only; never pass `DxUi` C++ across DLL ABIs |
| **Settings store** | [JSON/JSON5 through `yyjson`](../../RedSalamander/Specs/Core/Core_Settings.md) under `%LOCALAPPDATA%\RedSalamander\Settings` + `Specs/SettingsStore.schema.json` | `%LOCALAPPDATA%\RedXe` JSON/JSON5 (`yyjson`) + event-blocked watcher + [`Specs/SettingsStore.schema.json`](../../RedXe/Specs/SettingsStore.schema.json) (staged `Settings/SettingsStore.schema.json`; `"RedXe.settings.schema.json"` alias) | `%LOCALAPPDATA%\RedPrism` JSON/JSON5 (`yyjson`, atomic save + live reload) + [`Specs/SettingsStore.schema.json`](../../RedPrism/Specs/SettingsStore.schema.json) | Finite JSON5 through `yyjson`, a coalesced watcher, root `SettingsStore.schema.json`, and cold migration from the legacy text file ([settings contract](../../RedTilde/Specs/Core/Core_Settings.md)) | Settings validated by [SettingsStore.schema.json](../../RedMonitor/Specs/SettingsStore.schema.json) (see [Core_Architecture.md](../../RedMonitor/Specs/Core/Core_Architecture.md)) | Consumer-owned (`ThemeColors.h` supplied by host) |
| **Skill folder** | `.agents/skills/` | `.agents/skills/` | `.agents/skills/` | `.agents/skills/` | `.agents/skills/` | `.agents/skills/` |

## Critical Cross-Boundary Rules

1. **`DxUi` Never Crosses a Plugin DLL Boundary**: Consumers link one static `DxUi.lib`. Neither `DxUi` C++ types, STL containers, WIL wrappers, nor C++ exceptions may cross `RedSalamander` or `RedXe` plugin ABIs.
2. **`EmbeddedHost` vs `WindowHost`**:
   - `EmbeddedHost` (`RedPrism` `ChromeHost`, `RedXe` `AVControl`) borrows the application's `ID3D11Device` and owns **no** swap chain, HWND, worker thread, or timer. `Prepare(w, h, dpi)` rasterizes changed content; `Composite(ctx, viewport)` draws with premultiplied alpha. Note: `EmbeddedHost::Prepare` clobbers PS SRV slot 0 and OM render targets—rebind downstream pipeline state afterward.
   - `WindowHost` / `ControlHost` (`RedTilde`, standalone `DxUi` hosts) manages Win32 presentation, TSF/IME text services, and UI Automation providers directly.
3. **Zero Polling & Bounded Queues**: Across every product, idle, hidden, minimized, and occluded windows block on OS events (`WaitPool`, directory change handles, fence events) and consume zero steady-state passes.

Return to [Index.md](Index.md).
