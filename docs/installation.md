# Installation

## Requirements

| Requirement | Detail |
|---|---|
| Operating system | Windows, 64-bit |
| [AutoHotkey](https://www.autohotkey.com/) | Version 2 (not needed for the compiled `.exe`) |
| Path of Exile 2 | **Windowed Fullscreen** mode |
| Game interface | Either layout of the Currency Exchange, for screen reading: controller (gamepad) or keyboard and mouse (see [The controller layout](screen-reader.md#the-controller-layout) and [The keyboard-and-mouse layout](screen-reader.md#the-keyboard-and-mouse-layout)) |
| Monitor resolution | 16:9. The screen positions were measured at 1920×1080 and are scaled to other 16:9 sizes. Other shapes need **Calibrate**, in either layout (see [Usage](usage.md#calibration)) |
| Internet connection | Needed on the first start, for the item list and the icons |
| The C parts, from the scripts | `Lib/Match.dll` (always) and `Lib/Screen/Pixels.dll`, `Names.dll`, `Numbers.dll` (for screen reading), all built once with `Build-DLLs.cmd` at the repository's root, which needs Visual Studio's free C++ build tools. The compiled version comes with them |

AutoHotkey is a free scripting language for Windows. It's mostly known for keyboard shortcuts, but it can also draw
windows and read pixels from the screen, which is all this tool needs. The tool is a set of AutoHotkey scripts (`.ahk`
files): plain text files that AutoHotkey runs directly, with no build step apart from the C parts below.

The heavy loops are C instead, because AutoHotkey runs a loop one step at a time, far too slowly for millions of
pixels and comparisons:

- **The screen reader's pixel loops** (finding shapes in a picture, comparing an item's picture with 728 icons), in
  `Lib/Screen/Pixels.c`.
- **The screen reader's letters and digits** (comparing each shape with the stored letters and digits, see
  [Reading item names](screen-reader.md#reading-item-names)), in `Lib/Screen/Names.c` and `Numbers.c`. With the pixel
  loops, a whole read of a saved picture takes about 8 to 16 ms on average.
- **The matching of item names** (finding the item closest to the letters read or a name typed, see
  [Turning the letters into an item](screen-reader.md#turning-the-letters-into-an-item)), in `Lib/Match.c`: about a
  millisecond against the 728 names.

The C code is compiled into four *DLLs* (files of compiled functions that a program loads while it runs): `Match.dll`,
and the screen reader's `Pixels.dll`, `Names.dll` and `Numbers.dll`. They need nothing but Windows itself: no runtime
and no "Visual C++ Redistributable". Without one of the screen reader's three, the tool still runs, with screen reading
switched off, and the status line names the missing ones. Without `Match.dll`, it doesn't start: every name the tool checks goes through it, typed ones too, and a message names the missing file.

To build them from the scripts, install Visual Studio's free Build Tools with the "Desktop development with C++"
workload (a download of a few GB; the installer needs administrator rights), then run `Build-DLLs.cmd` once, from
the repository's root: it writes each DLL beside its C file, `src/Lib/Match.dll` and the three in `src/Lib/Screen/`
(copy `src/` after that). Given a folder (`Build-DLLs.cmd C:\PoE2`), it writes them all there instead, as the compiled
version keeps them beside its `.exe`. They need 64-bit AutoHotkey (`AutoHotkey64.exe`, the default on 64-bit Windows):
a 64-bit DLL can't load into the 32-bit version. The compiled version needs none of this.

**Why Windowed Fullscreen?** The tool reads the game's picture from the screen. In exclusive fullscreen, Windows hands
the screen over to the game, and other programs can't see what's on it.

## Compiled version

For anyone who'd rather not install AutoHotkey, each GitHub release has the compiled tool, which runs on its own, in
two zips, one per version:

- `PoE2-CX-Optimizer-<version>.zip`: `PoE2-CX-Optimizer.exe`, with screen capture. Beside it, `Match.dll` (needed to
  start) and the screen reader's `Pixels.dll`, `Names.dll` and `Numbers.dll`.
- `PoE2-CX-Optimizer-no-screen-capture-<version>.zip`: `PoE2-CX-Optimizer-no-screen-capture.exe`, built without
  `Lib/Screen/` (see [Usage](usage.md#working-without-screen-reading)), with `Match.dll` alone: nothing of the screen
  reader.

The data files have the same names in both, so moving from one version to the other means copying them across (see
[Settings and saved data](configuration.md#saved-data)); the item list and icons are built again on the first start.

After unzipping, start the exe. The first start then goes as described below, with `Content/Build-Content.exe` in
place of `Content/Build-Content.ahk`. The rest of this page is about the script version.

## Folder layout

The tool is the `src/` folder of the repository. The folder can go anywhere, but its layout must stay as it is:

```text
PoE2-CX-Optimizer.ahk   ← the script to start
Lib/                    Core, Api, History, Routing, UI, Icons, Match.dll (required),
                        Screen (optional, with its Pixels.dll, Names.dll and Numbers.dll)
Content/                App.ico, Build-Content.ahk and Build-KeyNames.ahk; KeyboardNames.png and KeyboardNames.txt,
                        the item names drawn for the keyboard-and-mouse layout, and GamepadNames.png and
                        GamepadNames.txt, for the controller layout
```

The tool saves its data in the same folder (see [Settings and saved data](configuration.md#saved-data)). Copying a new
version over an existing folder leaves the data where it is.

## First start

1. Start `PoE2-CX-Optimizer.ahk`. Without `Lib/Match.dll`, a message names it and the tool closes: build it first (see
   [Requirements](#requirements)).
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
