<a id="english"></a>

<p align="center">
  <img src="docs/images/plume.png" width="132" alt="PlumeStudio icon">
</p>

<h1 align="center">PlumeStudio · 羽标</h1>

<p align="center"><strong>Design one theme for 42 macOS cursors.</strong><br>调好一套光标，让箭头、文本、拖放和缩放各有自己的样子。</p>

<p align="center">
  <a href="#english"><img alt="English" src="https://img.shields.io/badge/Language-English-24292f"></a>
  <a href="#zh-cn"><img alt="简体中文" src="https://img.shields.io/badge/语言-简体中文-6456ED"></a>
  <a href="https://github.com/QiushanHuang/PlumeStudio/releases/latest"><img alt="Release" src="https://img.shields.io/github/v/release/QiushanHuang/PlumeStudio?color=6456ED"></a>
  <a href="#install"><img alt="macOS 14+" src="https://img.shields.io/badge/macOS-14%2B-22233C?logo=apple"></a>
  <a href="#install"><img alt="Apple Silicon" src="https://img.shields.io/badge/Apple_Silicon-arm64-007F73"></a>
  <a href="LICENSE"><img alt="MIT" src="https://img.shields.io/badge/License-MIT-346EAF"></a>
</p>

<p align="center">
  <strong><a href="https://github.com/QiushanHuang/PlumeStudio/releases/download/v1.2/PlumeStudio-1.2-macos-arm64.zip">Download for Mac · 下载 1.2</a></strong> &nbsp;·&nbsp;
  <a href="https://github.com/QiushanHuang/PlumeStudio/releases/download/v1.2/SHA256SUMS.txt">SHA-256</a> &nbsp;·&nbsp;
  <a href="https://github.com/QiushanHuang/PlumeStudio/releases/tag/v1.2">Release notes</a> &nbsp;·&nbsp;
  <a href="docs/guide.zh-CN.md">使用手册</a>
</p>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/workspace-dark.png">
  <img src="docs/images/workspace.png" width="100%" alt="PlumeStudio showing the cursor library, preview and theme controls">
</picture>

PlumeStudio is a native Mac editor for the whole cursor family. Set a shared palette, then give a single cursor its own shape or color. When you move from text to a link or a draggable item, macOS chooses the matching role. PlumeStudio supplies the artwork for each supported role.

The interface is in **Simplified Chinese**. The editor runs locally, with no account, login item or background helper.

## Try a theme

![Five built-in themes applied to nine cursor roles](docs/images/presets.gif)

*The strip cycles through the five presets. Each cursor is a static image that changes with the task.*

| What you want to do | Where to start |
| --- | --- |
| Style the whole set | Choose **整套样式**. Set fill, outline, optional accent, opacity and size. |
| Change a single cursor | Select it on the left, choose **仅此光标**, then edit. **跟随整套** restores shared styling and keeps its image and hotspot. |
| See how it feels | Hover over the six tiles. Hold the open hand to try grabbing. Use **1:1** and the split background to check size and contrast. |
| Draw a replacement | Choose **绘制** for the 32 × 32 pixel editor, or import a PNG from **…**. Set **点击点** to the pixel that should register a click. |
| Keep a copy | Use **⌘S** for a complete JSON theme, including custom images and hotspots. **⌘E** exports the selected image as a PNG. |

<details>
<summary>Inside the pixel editor</summary>

<p align="center"><img src="docs/images/pixel-editor.png" width="624" alt="Pixel canvas, pen and eraser with actual-size previews on two backgrounds"></p>

Each stroke has its own undo step. Imported or painted images keep their colors and follow the size and opacity controls. A PNG can be up to 2 MB and 2048 pixels per side.

</details>

## Install

1. Download the [Apple Silicon ZIP](https://github.com/QiushanHuang/PlumeStudio/releases/download/v1.2/PlumeStudio-1.2-macos-arm64.zip). To verify it, put [SHA256SUMS.txt](https://github.com/QiushanHuang/PlumeStudio/releases/download/v1.2/SHA256SUMS.txt) alongside it and run `shasum -a 256 -c SHA256SUMS.txt` in that folder.
2. Unzip and move **羽标.app** to Applications. The app is ad hoc signed and has no Apple notarization. macOS may block a downloaded copy. You can also [build locally](#build).
3. Open the app and try the preview. Editing a draft leaves your system cursors unchanged.

**Compatibility.** The editor targets macOS 14 and later. Development and read-only system checks used macOS 27.0.1 on Apple Silicon. System-wide replacement is optional and uses private SkyLight interfaces. An OS update can break it. Apps that draw their own pointers, games and protected screens can keep their own cursors.

## Apply and restore

- **Apply** with **应用到系统**. PlumeStudio saves the current cursors before the first write, checks 44 registrations for 42 roles and attempts recovery if a write or check fails. A successful check confirms the registered images. Individual apps can still display their own pointers.
- **Check** using the status button. If custom macOS pointer colors conflict with a theme, applying is paused. Resetting pointer colors in System Settings → Accessibility → Display → Pointer restores the system fill and outline colors. Return to the app and check again.
- **Restore** with **恢复原光标** before removing the app. Quitting alone may leave the theme active. Keep the backup until recovery succeeds.

<details>
<summary>Local files and recovery from Terminal</summary>

The draft and the first backup live in `~/Library/Application Support/PlumeStudio/` as `Draft.json` and `Before.plist`. Reapplying a theme keeps that first backup. A successful restore removes it.

For a read-only comparison, run the following command with the app in Applications.

```sh
"/Applications/羽标.app/Contents/MacOS/Plume" --diagnose
```

If the window cannot open, the following command **replaces your current cursors with the saved originals**. It can override changes made by another cursor utility.

```sh
"/Applications/羽标.app/Contents/MacOS/Plume" --restore
```

</details>

<a id="build"></a>

## Build from source

Use an Apple Silicon Mac with Xcode selected as the active developer directory. The scripts use the macOS SDK and built-in tools. The app has no third-party packages.

```sh
git clone https://github.com/QiushanHuang/PlumeStudio.git
cd PlumeStudio
./build.sh
open "dist/羽标.app"
```

Run `./test.sh` in a graphical Mac session. The tests read available system cursors, render the editor offscreen and exercise writes and restoration against a simulated registry. `./Tools/package.sh` uses Python 3’s standard library to package the app with a UTF-8 filename, verifies the extracted signature and produces `SHA256SUMS.txt`. To refresh the README artwork, run `./Tools/showcase.sh` after the build and tests.

[Implementation notes](docs/implementation.md) · [Performance measurements](docs/performance.md) · [MIT license](LICENSE)

---

<a id="zh-cn"></a>

## 简体中文

**羽标**是一款原生 Mac 光标主题编辑器。先给 42 种光标定下共同的配色和尺寸，再为个别场景单独画图。指针移过文字、链接或可拖动物体时，macOS 会根据场景选择对应的光标。

[下载 1.2](https://github.com/QiushanHuang/PlumeStudio/releases/download/v1.2/PlumeStudio-1.2-macos-arm64.zip) · [校验文件](https://github.com/QiushanHuang/PlumeStudio/releases/download/v1.2/SHA256SUMS.txt) · [详细手册](docs/guide.zh-CN.md) · [English](#english)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/workspace.png">
  <img src="docs/images/workspace-dark.png" width="100%" alt="羽标工作区，左侧是场景列表，中央是预览和试用区，右侧是样式参数">
</picture>

### 第一次使用

1. **先选一套风格。** 在右侧试试鸢尾、石墨、珊瑚、薄荷或初雪。可调整填色、描边、大小和不透明度，也能单独关闭点缀。
2. **试试场景切换。** 在下方六个区域移动鼠标，按住手掌试抓取。用 1:1 和明暗对照检查实际尺寸与辨识度。
3. **精调某个光标。** 用 ⌘F 搜索，选「仅此光标」后单独修改。可[自己绘制](docs/images/pixel-editor.png)或导入 PNG，再用「点击点」标出真正响应点击的位置。
4. **保存与应用。** ⌘S 另存整套主题，⌘E 导出单张 PNG。只有确认「应用到系统」后才会尝试替换系统光标。

### 安装与恢复

下载包适用于 Apple 芯片 Mac，解压后将 **羽标.app** 移至「应用程序」。编辑器的部署目标为 macOS 14 及以上。应用使用本地临时签名，未经 Apple 公证，若系统阻止打开，可按上方[源码构建步骤](#build)在本机编译。

全局替换依赖 macOS 私有接口。开发与只读检查环境为 macOS 27.0.1。系统更新、自绘指针和受保护界面都可能影响显示。首次应用前会备份原光标，后续换主题保留这份备份。退出应用后样式可能继续生效，卸载前请先点「恢复原光标」。

状态面板可以核对登记结果。若看到指针颜色冲突，请先阅读[颜色设置及故障恢复说明](docs/guide.zh-CN.md)。草稿和备份保存在本机，应用无需账号或常驻辅助程序。

[实现与参考项目](docs/implementation.md) · [性能测试](docs/performance.md) · [MIT 许可](LICENSE)
