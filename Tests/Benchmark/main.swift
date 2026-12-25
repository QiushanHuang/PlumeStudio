import Darwin
import SwiftUI

// Disposable offscreen view. Update a real observation graph once per sample.
let app = NSApplication.shared
#if STUDIO_CURRENT
  let doc = Document(
    draft: URL(fileURLWithPath: "build/unused.json"),
    backup: URL(fileURLWithPath: "build/unused.plist"), makeStore: { nil }, customColors: { false })
#else
  let doc = Document()
#endif
doc.allowSave = false
doc.active = false
doc.conflict = false
let host = NSHostingView(rootView: Studio(doc: doc))
let window = NSWindow(
  contentRect: NSRect(x: 0, y: 0, width: 1050, height: 720), styleMask: [.titled],
  backing: .buffered, defer: false)
window.contentView = host
#if STUDIO_CURRENT
  // A standalone UI fixture. Registration and autosave are unavailable here.
  if CommandLine.arguments.contains("--window") {
    let menu = NSMenu()
    let root = NSMenu(title: "羽标预览")
    root.addItem(
      withTitle: "退出", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    menu.addItem(withTitle: "羽标预览", action: nil, keyEquivalent: "").submenu = root
    let edit = NSMenu(title: "编辑")
    for (label, selector, key) in [
      ("复制", "copy:", "c"), ("粘贴", "paste:", "v"), ("全选", "selectAll:", "a"),
    ] {
      edit.addItem(withTitle: label, action: NSSelectorFromString(selector), keyEquivalent: key)
    }
    menu.addItem(withTitle: "编辑", action: nil, keyEquivalent: "").submenu = edit
    app.mainMenu = menu
    app.setActivationPolicy(.regular)
    window.styleMask = [.titled, .resizable, .miniaturizable]
    window.title = "羽标交互测试"
    window.center()
    window.makeKeyAndOrderFront(nil)
    app.activate(ignoringOtherApps: true)
    app.run()
    exit(0)
  }
#endif
let initial = Theme()
let arrow = Role.all[0]
let png = Stamp(png: initial.render(arrow, 1024).pngData!)
func flushView() {
  host.layoutSubtreeIfNeeded()
  window.displayIfNeeded()
  CATransaction.flush()
}
func run(_ label: String, _ setup: Theme, _ update: (Int, inout Theme) -> Void) {
  doc.theme = setup
  RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.12))
  for i in 0..<4 {
    update(i, &doc.theme)
    flushView()
  }
  let n = 60
  let start = clock()
  let a = perfRenders
  let b = perfCursors
  let c = perfDecodes
  #if STUDIO_CURRENT
    if CommandLine.arguments.contains("--gesture") { doc.beginGesture() }
  #endif
  for i in 0..<n {
    autoreleasepool {
      update(i + 4, &doc.theme)
      flushView()
    }
  }
  #if STUDIO_CURRENT
    if CommandLine.arguments.contains("--gesture") {
      doc.endGesture()
      flushView()
    }
  #endif
  let elapsed = Double(clock() - start) * 1000 / Double(CLOCKS_PER_SEC)
  print(label, String(format: "%.2f", elapsed), perfRenders - a, perfCursors - b, perfDecodes - c)
}
print("case cpu_ms renders cursors decodes")
run("hotspot", initial) { i, t in t.points[0] = CGPoint(x: i % 30, y: (2 * i) % 32) }
run("localInk", initial) { i, t in t.local[0] = Palette(ink: 0x201100 + 97 * i) }
run("opacity", initial) { i, t in t.base.opacity = 0.25 + 0.01 * Double(i) }
var image = initial
image.stamps[0] = png
run("pngSize", image) { i, t in t.base.size = 20.0 + Double(i % 45) }
let t = clock()
let r = perfRenders
let k = perfCursors
RunLoop.main.run(until: Date(timeIntervalSinceNow: 1.0))
print(
  "idle1s", String(format: "%.2f", Double(clock() - t) * 1000 / Double(CLOCKS_PER_SEC)),
  perfRenders - r, perfCursors - k)
