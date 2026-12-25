# Editor performance · 性能验证

The table reports process CPU time in milliseconds for 60 offscreen editor updates, using the median of three runs on the same Apple Silicon Mac. These figures exclude pointer event delivery and the system color panel. They do not measure screen latency or battery life. The built-in renderer, cursor constructor and PNG decoder were instrumented in temporary source copies.

[Raw runs](../Tests/Results/1.2.json) · [Benchmark harness](../Tests/Benchmark/main.swift) · [README](../README.md)

## 1.2 性能验证

在同一台 Apple Silicon Mac 上轮换测试 1.1 原版、1.2 优化版逐次更新和 1.2 优化版连续拖动。每种各运行三次，取中位数。用 Swift 优化构建加载 1050 × 720 pt 的离屏窗口，每项预热四次，随后连续更新 60 次，每次刷新布局和显示。测试不读写用户草稿，不应用系统光标。

| 操作 | 1.1 CPU 毫秒 | 1.2 CPU 毫秒 | CPU 时间减少 | 图像绘制次数 | 原生光标创建次数 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 修改点击坐标 | 1841 | 183 | 90% | 2,460 → 0 | 480 → 1 |
| 修改单项填色 | 2021 | 805 | 60% | 2,460 → 300 | 480 → 60 |
| 调整整套不透明度 | 2444 | 962 | 61% | 2,460 → 14 | 480 → 7 |
| 调尺寸，含一张 1024 px 的 PNG | 5842 | 793 | 86% | 2,460 → 51 | 480 → 7 |

连续拖动按一次手势计，包含松手后更新光标的工作。单项填色按 60 次独立改值计。表中 CPU 时间是整个进程处理 60 次更新的累计值。测试直接向文档写入坐标、色值、透明度或尺寸，使用默认预览页，不含鼠标事件传递、点击点编辑覆盖层或系统取色器的耗时。无法由此推算实际帧率。图像计数以光标渲染函数调用为准，不含 SwiftUI 自身的绘制。预热后的 PNG 解码请求为 540 → 0 次。每个测试进程结束前观察 1 秒空闲期，均未发生额外光标绘制或创建。

这组场景的进程峰值常驻内存中位数为 1.1 版 139.0 MiB，1.2 版逐次更新 144.3 MiB、连续拖动 145.8 MiB。内存使用受缓存和系统回收策略影响。本机存在其他负载，结果仅适用于本次样本。没有直接测量瓦数、耗电量或续航。

三轮对照完成后，增加了重开应用时手动核对草稿的入口。使用最终源码分别重跑独立更新和连续拖动各一次，绘图、光标创建和 PNG 解码次数均与上表所用中位数一致。末轮耗时单独放在 final_check 中，未并入三轮统计。

查看[原始数据](../Tests/Results/1.2.json)。使用 `python3 Tests/benchmark.py Sources 3` 复测逐次更新，末尾加 `--gesture` 复测拖动。用 `python3 Tests/compare.py 旧版基准程序路径 新版基准程序路径 输出.json` 轮换比较。测试程序从独立的源码副本编译，发布包不含计数器。
