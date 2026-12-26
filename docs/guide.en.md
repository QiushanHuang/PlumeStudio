# PlumeStudio user guide

[![Home](badges/english.svg)](../README.md#english) [![简体中文](badges/zh-hans.svg)](guide.zh-CN.md) [![Download for Mac](badges/download-en.svg)](https://github.com/QiushanHuang/PlumeStudio/releases/download/v1.3/PlumeStudio-1.3-macos-arm64.zip)

## Choose a language

Open the globe menu beside the app name or the **Language** submenu in the application menu. Choose **System Default**, **English** or **简体中文**. System Default uses the first supported language in your preferred list, falling back to English. All Chinese language variants use Simplified Chinese. The choice is local to this Mac and does not travel with a theme. Finder, standard system panels and other macOS-owned controls can follow the OS language.

The app may appear as **PlumeStudio** or **羽标** in Finder. The actual bundle folder is still `羽标.app`, so the commands below work in both languages.

## Try a theme before applying

1. Press ⌘F to search for a cursor or group. Both English and Chinese names work in either interface. Use the filter to see cursors with a local style, a custom image or a custom hotspot.
2. Under **Whole Theme**, choose a preset. A preset changes colors, size, opacity, outline width and arrow shape while preserving the accent switch. The sidebar keeps thumbnails legible at low opacity. Check actual opacity in the main preview or the light and dark samples.
3. Choose **This Cursor** to edit one role. **Use Theme** removes its separate style and keeps any image or hotspot. Decorative accents are optional. Functional marks such as plus and minus stay visible with accents off.
4. Hover over the six trial areas. Press and hold **Open Hand** to preview grabbing. Click a tile to select it. Use **1:1** to inspect actual size and the split background to check contrast.
5. Press ⌘S to save a JSON theme with embedded artwork and hotspots. Press ⌘E to export a single image at four times its point size. The PNG file does not store a hotspot.

## Make your own cursor

**Draw** opens the pixel editor. Use the pen, eraser and width controls to paint in a 32 × 32 grid. The two samples use your current size and opacity. The editor has its own undo and redo history. **Use Artwork** replaces only the selected image and keeps its hotspot.

The **…** menu accepts a PNG up to 2 MB and 2048 pixels per side. The image is centered without stretching and starts with a centered hotspot. Imported and painted colors stay fixed. **Use Vector** removes the custom image and custom hotspot. You can undo that change.

Turn on **Hotspot** and click the point that should hit a target. You can also drag the red ring or change X and Y by one step. Coordinates start at the top left. **Reset** returns to the default for that artwork.

## System cursors and recovery

Other cursor tools can overwrite changes. Disable them before using **Apply to macOS**. If custom pointer colors are active, the app pauses system application. To remove that conflict, note your existing colors, then choose **Reset Colors** in System Settings → Accessibility → Display → Pointer. This restores the system fill and outline colors. Return to PlumeStudio and choose **Check Again**.

The system path uses private interfaces. It checks visibility and preserves the first backup across applications. The two screenshot roles each have two identifiers, so 42 roles map to 44 entries. A successful comparison confirms the registered images, sizes and hotspots. It cannot verify how every app displays its pointers. Wait and counting roles use static artwork.

After relaunch, if you have a backup, the status panel offers **Check Current Draft**. The check is read-only. Further editing invalidates the comparison. **Restore Cursors** replaces the current system cursors with the first backup, including any cursors since changed by other tools. The draft stays in place.

The local files are `~/Library/Application Support/PlumeStudio/Draft.json` and `~/Library/Application Support/PlumeStudio/Before.plist`. Keep the backup until recovery succeeds. Successful recovery removes it. Quitting does not automatically restore the system. Logging in again or a system reset can remove a theme.

For a read-only diagnostic report, run the following command after moving the app to Applications.

```sh
"/Applications/羽标.app/Contents/MacOS/Plume" --language en --diagnose
```

The language option changes the output of this invocation only. You can substitute `zh-Hans` or `system`.

If the app window cannot open, the next command **restores the saved originals and overwrites the current system cursors**.

```sh
"/Applications/羽标.app/Contents/MacOS/Plume" --language en --restore
```
