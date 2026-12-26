<a id="english"></a>

<p align="center">
  <a href="#english"><img src="docs/badges/english.svg" alt="English"></a>
  <a href="#zh-cn"><img src="docs/badges/zh-hans.svg" alt="简体中文"></a>
</p>

<p align="center"><img src="docs/images/plume.png" width="112" alt="PlumeStudio app icon"></p>
<h1 align="center">PlumeStudio</h1>
<p align="center"><strong>Design one theme for 42 macOS cursors.</strong></p>

<p align="center">
  <a href="https://github.com/QiushanHuang/PlumeStudio/releases/download/v1.3/PlumeStudio-1.3-macos-arm64.zip"><img src="docs/badges/download-en.svg" alt="Download PlumeStudio 1.3 for Apple Silicon"></a>
  <a href="https://github.com/QiushanHuang/PlumeStudio/releases/tag/v1.3"><img src="docs/badges/release-en.svg" alt="Release 1.3"></a>
  <a href="https://github.com/QiushanHuang/PlumeStudio/releases/download/v1.3/SHA256SUMS.txt"><img src="docs/badges/checksum.svg" alt="Download SHA-256 checksums"></a>
</p>
<p align="center">
  <a href="#install-en"><img src="docs/badges/mac.svg" alt="Install on macOS 14 or later, Apple Silicon"></a>
  <a href="docs/guide.en.md"><img src="docs/badges/guide-en.svg" alt="User guide"></a>
  <a href="#build-en"><img src="docs/badges/build-en.svg" alt="Build from source"></a>
  <a href="LICENSE"><img src="docs/badges/license.svg" alt="MIT license"></a>
</p>

PlumeStudio is a native Mac editor for the entire cursor family. Set a shared palette, then give individual cursors their own artwork or hotspot. As you move between text, links and draggable items, macOS selects the corresponding cursor. Each design is a static image.

**New in 1.3** · Use the globe next to the app name to switch between **English**, **Simplified Chinese** and **System Default**. The interface changes immediately and remembers your choice. Search in either language while keeping your theme, selection and undo history.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/workspace-dark-en.png">
  <img src="docs/images/workspace-en.png" width="100%" alt="English editor with a cursor library, preview, six hover targets and theme controls">
</picture>

## Make your first theme

![Nine cursor roles rendered with the five built-in presets](docs/images/presets-en.gif)

| Task | In the editor |
| --- | --- |
| Style the set | Choose **Whole Theme** and a preset. Adjust fill, outline, accent, size and opacity. |
| Refine one cursor | Choose **This Cursor**. **Use Theme** restores shared styling while keeping the image and hotspot. |
| Check the result | Hover over the six tiles. Hold the open hand to try grabbing. Compare the cursor at **1:1** on light and dark backgrounds. |
| Draw or import | Choose **Draw** for the 32 × 32 pixel editor, or import a PNG from **…**. Set **Hotspot** where a click should land. |
| Share your work | **⌘S** exports the complete theme as JSON. **⌘E** exports the selected artwork as a PNG. |

<details>
<summary>Inside the pixel editor</summary>
<p align="center"><img src="docs/images/pixel-editor-en.png" width="624" alt="English pixel editor with pen and eraser tools and actual-size previews"></p>

Each stroke has its own undo step. Imported and painted images keep their colors and follow the size and opacity controls. A PNG can be up to 2 MB and 2048 pixels per side.
</details>

<a id="install-en"></a>

## Install, apply and restore

1. Download the Apple Silicon ZIP and the SHA-256 file above. To verify the archive, run `shasum -a 256 -c SHA256SUMS.txt` in the folder containing both files.
2. Quit an older copy before updating. Unzip and move the app to Applications. This build is ad hoc signed and has no Apple notarization. macOS may block downloaded copies.
3. Preview your theme. **Apply to macOS** saves the first backup before writing and checks 44 registrations for 42 cursor roles. Reapplying keeps the original backup.
4. Use the status button to check the registered images. Choose **Restore Cursors** before removing the app. Quitting alone may leave a theme active.

The editor targets macOS 14 and later. Development and read-only system checks used macOS 27.0.1 on Apple Silicon. System replacement uses private SkyLight interfaces and may break after an OS update. Custom pointers, games and protected screens can keep their own cursors. The guide covers pointer color conflicts and recovery from Terminal.

<a id="build-en"></a>

## Build and test

On an Apple Silicon Mac with Xcode selected, run the following commands from Terminal.

```sh
git clone https://github.com/QiushanHuang/PlumeStudio.git
cd PlumeStudio
./build.sh
./test.sh
```

The app is in `dist/`. Tests use a graphical Mac session, read available system cursors and simulate writes and recovery. The editor uses no third-party packages or background helper. To create a ZIP and checksums, use `./Tools/package.sh` with Python 3 installed.

<p>
  <a href="docs/guide.en.md"><img src="docs/badges/guide-en.svg" alt="User guide and recovery"></a>
  <a href="docs/implementation.md"><img src="docs/badges/code-en.svg" alt="Implementation notes"></a>
  <a href="docs/performance.md"><img src="docs/badges/speed-en.svg" alt="Benchmarks from 1.2"></a>
  <a href="https://github.com/QiushanHuang/PlumeStudio/issues"><img src="docs/badges/issues-en.svg" alt="Report an issue"></a>
</p>

---

<a id="zh-cn"></a>

<p align="center">
  <a href="#english"><img src="docs/badges/english.svg" alt="English"></a>
  <a href="#zh-cn"><img src="docs/badges/zh-hans.svg" alt="简体中文"></a>
</p>

<h2 align="center">羽标 · Mac 光标工作室</h2>
<p align="center"><strong>一套配色，42 种光标。</strong></p>

<p align="center">
  <a href="https://github.com/QiushanHuang/PlumeStudio/releases/download/v1.3/PlumeStudio-1.3-macos-arm64.zip"><img src="docs/badges/download-zh.svg" alt="下载羽标 1.3，适用于 Apple 芯片 Mac"></a>
  <a href="https://github.com/QiushanHuang/PlumeStudio/releases/tag/v1.3"><img src="docs/badges/release-zh.svg" alt="1.3 更新说明"></a>
  <a href="https://github.com/QiushanHuang/PlumeStudio/releases/download/v1.3/SHA256SUMS.txt"><img src="docs/badges/checksum.svg" alt="下载 SHA-256 校验文件"></a>
</p>
<p align="center">
  <a href="#install-zh"><img src="docs/badges/mac.svg" alt="安装要求，macOS 14 及以上，Apple 芯片"></a>
  <a href="docs/guide.zh-CN.md"><img src="docs/badges/guide-zh.svg" alt="使用手册"></a>
  <a href="#build-zh"><img src="docs/badges/build-zh.svg" alt="源码构建"></a>
  <a href="LICENSE"><img src="docs/badges/license.svg" alt="MIT 许可"></a>
</p>

羽标是一款原生 Mac 光标主题编辑器。先给整套光标定下配色，再单独调整某个光标的图形或点击位置。鼠标移过文字、链接和可拖动物体时，macOS 会按场景切换对应的静态图形。

**1.3 新增双语界面** · 点击应用名称旁的地球按钮，在「简体中文」「English」和「跟随系统」之间即时切换。重开应用会记住选择。两种界面都支持中英文搜索，切换语言时保留主题、选中的光标和撤销历史。

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/workspace-dark.png">
  <img src="docs/images/workspace.png" width="100%" alt="羽标中文界面，左侧列表、中央预览与场景试用、右侧样式参数">
</picture>

## 制作第一套主题

![鸢尾、石墨、珊瑚、薄荷和初雪五套内置预设对照](docs/images/presets.gif)

| 想做什么 | 操作 |
| --- | --- |
| 统一风格 | 选择「整套样式」和一套预设，调整填色、描边、点缀、大小和不透明度。 |
| 只改某一项 | 切换到「仅此光标」。点「跟随整套」恢复共享样式，保留单项图片和点击点。 |
| 检查效果 | 在六个试用区悬停，按住手掌试抓取。用 1:1 和明暗对照检查实际大小和对比度。 |
| 自己画图 | 点「绘制」进入 32 × 32 像素画布，或从「…」导入 PNG，再用「点击点」确定落点。 |
| 保存与分享 | ⌘S 另存完整 JSON 主题，⌘E 将当前图形导出为 PNG。 |

<details>
<summary>展开查看像素编辑器</summary>
<p align="center"><img src="docs/images/pixel-editor.png" width="624" alt="中文像素编辑器和浅深色实际尺寸样张"></p>

每笔都能单独撤销。导入或绘制的图片保留原色，大小和不透明度仍可调整。单张 PNG 不超过 2 MB，长宽各不超过 2048 像素。
</details>

<a id="install-zh"></a>

## 安装、应用与恢复

1. 下载上方的 Mac 压缩包和校验文件。需要校验时，在两个文件所在目录执行 `shasum -a 256 -c SHA256SUMS.txt`。
2. 更新前退出旧版。解压后把「羽标.app」移到「应用程序」。当前构建采用本地临时签名，未经 Apple 公证，系统可能阻止打开。
3. 先在应用内试用。确认「应用到系统」后，羽标会在首次写入前备份，再检查 42 种光标对应的 44 个系统登记项。以后换主题仍保留首次备份。
4. 点击顶部状态按钮核对登记结果。退出软件后主题可能继续生效，卸载前请先点「恢复原光标」。

编辑器面向 macOS 14 及以上版本。开发和只读检查环境为 Apple 芯片 Mac、macOS 27.0.1。全局替换使用私有接口，系统更新可能影响兼容性。自绘光标、游戏及受保护界面可能保留原样式。指针颜色冲突和终端恢复步骤见使用手册。

<a id="build-zh"></a>

## 源码构建与测试

在已选用 Xcode 工具链的 Apple 芯片 Mac 上打开终端。

```sh
git clone https://github.com/QiushanHuang/PlumeStudio.git
cd PlumeStudio
./build.sh
./test.sh
open "dist/羽标.app"
```

测试需要图形登录会话，仅读取实际系统光标，写入和恢复使用模拟服务。软件无需第三方依赖或常驻辅助程序。已安装 Python 3 时，可用 `./Tools/package.sh` 生成压缩包和校验文件。

<p>
  <a href="docs/guide.zh-CN.md"><img src="docs/badges/guide-zh.svg" alt="使用与恢复手册"></a>
  <a href="docs/implementation.md"><img src="docs/badges/code-zh.svg" alt="实现与参考项目"></a>
  <a href="docs/performance.md"><img src="docs/badges/speed-zh.svg" alt="1.2 性能测试"></a>
  <a href="https://github.com/QiushanHuang/PlumeStudio/issues"><img src="docs/badges/issues-zh.svg" alt="反馈问题"></a>
</p>
