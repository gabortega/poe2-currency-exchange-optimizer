# Installation

## Requirements

| Requirement | Detail |
|---|---|
| Operating system | Windows |
| [AutoHotkey](https://www.autohotkey.com/) | Version 2 |
| Path of Exile 2 | **Windowed Fullscreen** mode |
| Game interface | The controller (gamepad) layout of the Currency Exchange, for screen reading. The keyboard-and-mouse layout is not supported yet |
| Screen | 16:9. The screen positions were measured at 1920×1080 and are scaled to other 16:9 sizes. Other layouts need **Calibrate** (see [Usage](usage.md#calibration)) |
| Internet connection | Required on the first start, for the item list and the icons |

## Compiled version

Each GitHub release holds a zip with the compiled tool, which runs without AutoHotkey, in two versions:
`PoE2-CX-Optimizer.exe` with screen capture, and `PoE2-CX-Optimizer-no-screen-capture.exe` without it (compiled
without `Lib/ScreenReader.ahk`, see [Usage](usage.md#working-without-screen-reading)). Both use the same data files,
item list and icons in their folder. After extracting the zip, start either exe; the first start then proceeds as
described below, with
`content/Build-Content.exe` in place of `content/Build-Content.ahk`. The rest of this page describes the script
version.

## Folder layout

The tool is the `src/` folder of the repository. The folder can be placed anywhere, but its layout must stay as it is:

```text
PoE2-CX-Optimizer.ahk   ← the script to start
Lib/                    Core, Api, History, Routing, UI, Icons, ScreenReader (optional)
content/                app.ico, Build-Content.ahk
```

The tool writes its data into the same folder (see [Settings and saved data](configuration.md#saved-data)). When a new
version is copied over an existing folder, the data stays in place.

## First start

1. Start `PoE2-CX-Optimizer.ahk`.
2. The tool reports that the item list and the icons are missing, and asks to download them. **OK** starts the
   download. **Cancel** closes the tool.
3. `content/Build-Content.ahk` builds `content/items.jsonl` from PoE2DB, then downloads one icon per item into
   `content/icon/`. The download is at most 18 MB and can take several minutes.
4. The window of the tool opens.

When the download fails, the tool offers **Retry**. The parts already downloaded are kept.

[Item list and icons](content.md) describes the sources and the later updates.

## Upgrading from PoE2-Rates

Earlier versions of the tool were called PoE2-Rates. At start-up, files named `PoE2-Rates*` are renamed to the new
`PoE2-CX-Optimizer*` names, so saved rates, options and calibration carry over. A file that already has the new name is
never overwritten.

After the upgrade, the old `PoE2-Rates.ahk` script can be deleted. Starting it by mistake would begin again with empty
files.
