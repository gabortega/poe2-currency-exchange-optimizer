# Installation

## Requirements

| Requirement | Detail |
|---|---|
| Operating system | Windows |
| [AutoHotkey](https://www.autohotkey.com/) | Version 2 (not needed for the compiled `.exe`) |
| Path of Exile 2 | **Windowed Fullscreen** mode |
| Game interface | The controller (gamepad) layout of the Currency Exchange, for screen reading. The keyboard-and-mouse layout isn't supported yet |
| Screen | 16:9. The screen positions were measured at 1920×1080 and are scaled to other 16:9 sizes. Other layouts need **Calibrate** (see [Usage](usage.md#calibration)) |
| Internet connection | Needed on the first start, for the item list and the icons |

AutoHotkey is a free scripting language for Windows. It's mostly known for keyboard shortcuts, but it can also draw
windows and read pixels from the screen, which is all this tool needs. The tool is a set of AutoHotkey scripts (`.ahk`
files): plain text files that AutoHotkey runs directly, with no build step.

**Why Windowed Fullscreen?** The tool reads the game's picture from the screen. In exclusive fullscreen, Windows hands
the screen over to the game, and other programs can't see what's on it.

## Compiled version

For anyone who'd rather not install AutoHotkey, each GitHub release has a zip with the compiled tool, which runs on its
own. It holds two versions: `PoE2-CX-Optimizer.exe` with screen capture, and `PoE2-CX-Optimizer-no-screen-capture.exe`
without it (built without `Lib/Screen/`, see [Usage](usage.md#working-without-screen-reading)). Both share the
same data files, item list and icons in their folder, so switching between them keeps every saved rate.

After unzipping, start either exe. The first start then goes as described below, with `Content/Build-Content.exe` in
place of `Content/Build-Content.ahk`. The rest of this page is about the script version.

## Folder layout

The tool is the `src/` folder of the repository. The folder can go anywhere, but its layout must stay as it is:

```text
PoE2-CX-Optimizer.ahk   ← the script to start
Lib/                    Core, Api, History, Routing, UI, Icons, Screen (optional)
Content/                App.ico, Build-Content.ahk
```

The tool saves its data in the same folder (see [Settings and saved data](configuration.md#saved-data)). Copying a new
version over an existing folder leaves the data where it is.

## First start

1. Start `PoE2-CX-Optimizer.ahk`.
2. The tool reports that the item list and the icons are missing, and asks to download them. **OK** starts the
   download. **Cancel** closes the tool.
3. `Content/Build-Content.ahk` builds `Content/Items.jsonl` from PoE2DB, then downloads one icon per item into
   `Content/Icon/`. The download is 18 MB at most and can take several minutes.
4. The tool's window opens, greyed out, while it prepares the item pictures for the screen reader (once, in about a
   second; `Content/Grids.bin` keeps them for the next starts) and fetches GGG's last hour of rates. The status line
   says it's loading; when both are done, the window comes back and the status line shows the usual start text.

If the download fails, the tool offers **Retry**. Anything already downloaded is kept, so a retry picks up where the
last attempt stopped.

[Item list and icons](content.md) explains where all this comes from and how it's updated later.
