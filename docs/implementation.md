# Implementation notes · 实现说明

PlumeStudio builds a cursor from a shared palette, an optional role override, optional PNG artwork and a hotspot. The previews use AppKit cursor rectangles. The optional system path resolves SkyLight functions at runtime. These are private interfaces and can change with macOS updates.

| Component | Responsibility |
| --- | --- |
| [Art](../Sources/Art.swift) | 42 original vector roles, palette and theme validation |
| [Preview](../Sources/Preview.swift) | Bounded raster and cursor caches, native hover areas |
| [Document](../Sources/Document.swift) | Gesture history, serial draft writes, registration checks |
| [System](../Sources/System.swift) | 44 registrations, snapshot validation, readback and recovery |
| [Pixel](../Sources/Pixel.swift) | 32 × 32 painting, undo, redo and visible-area checks |
| [Tests](../Tests/main.swift) | Simulated write failures and recovery, document and UI checks |

The two screenshot roles have paired identifiers. Hidden cursors are excluded. Applying a theme first checks visibility at the configured size and opacity, then verifies the backup before writing. Each registration is checked at 1×, 2×, 5× and 10×. A write or readback error triggers a restore attempt. If that fails, keep the backup for recovery.

## Language resources in 1.3

The interface uses [typed keys](../Sources/Phrase.swift) and matching [English](../Resources/en.lproj/Localizable.strings) and [Simplified Chinese](../Resources/zh-Hans.lproj/Localizable.strings) string tables. Stable numeric roles keep JSON themes and system registrations independent of display names. The app observes the selected language and rebuilds its native menus without replacing the document. Background diagnostics read the same language through a synchronized snapshot.

Run `./test.sh` to check both sets of labels, field placeholders, role search, layout, errors and history preservation. After building and testing, use `./Tools/showcase.sh` to regenerate both languages’ screenshots and preset previews. Run `python3 Tools/badges.py` to regenerate README badges.

## 开源调研 · 2026-12-25

通过 GitHub 的许可、依赖锁定文件、提交和问题记录核查。以最近三个月内仍有功能开发且未归档为筛选依据。项目使用 SwiftUI、AppKit 和 Core Graphics 独立实现，不捆绑第三方代码或光标素材。系统符号名及编号属于互操作信息，并以本机读取结果核对。上游的兼容性声明仅代表各自环境。

| 项目与维护依据 | 方式与依赖 | 问题与采用的做法 |
| --- | --- | --- |
| [Curstyle](https://github.com/Narcissus-tazetta/Curstyle) · [MIT](https://github.com/Narcissus-tazetta/Curstyle/blob/main/LICENSE) · [12 月 22 日增加主题分组、收藏与自动切换](https://github.com/Narcissus-tazetta/Curstyle/commits/main/) | SwiftUI、C 桥接、动态查找 SkyLight 等符号。可注册系统光标，也可用后台覆盖层。[SwiftPM 锁定 Sparkle](https://github.com/Narcissus-tazetta/Curstyle/blob/main/Package.resolved)。 | 提交记录包含可见性与恢复、异常导入、动画内存和自动重应用竞争的修复。借鉴备份、回读、独立恢复入口，避免隐藏系统光标和后台覆盖。 |
| [MaCursor](https://github.com/writronic/MaCursor) · [GPL-3.0](https://github.com/writronic/MaCursor/blob/main/LICENSE) · [11 月 28 日 v3.0 功能提交](https://github.com/writronic/MaCursor/commit/24f09d31d2bfb2752172265142ca8a9555f4d7c1) | SwiftUI 与原生 CursorEngine，CGS 私有接口，主题库和辅助程序。[锁定 Sparkle 与 libwebp-xcode](https://github.com/writronic/MaCursor/blob/main/MaCursor.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved)。 | [#52](https://github.com/writronic/MaCursor/issues/52) 报告 4K 屏幕摇动放大时部分光标模糊，[#47](https://github.com/writronic/MaCursor/pull/47) 处理画布留白。羽标使用矢量重绘 1×、2×、5×、10× 图像，保留边距。像素图本身的分辨率仍有限。 |

另检查了 [Mousecape](https://github.com/alexzielenski/Mousecape) 和 [Mousecape-swiftUI 分支](https://github.com/TeFuirnever/Mousecape-swiftUI)。最近推送分别为 2024 年 7 月和 2025 年 12 月，GitHub API 未返回明确标准许可标识。仅用于了解历史问题，未作为活跃候选或代码来源。
