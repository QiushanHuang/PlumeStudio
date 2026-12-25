import SwiftUI

final class Delegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
  let doc = Document()
  var window: NSWindow!
  func applicationDidFinishLaunching(_ notification: Notification) {
    let menu = NSMenu()
    let item = menu.addItem(withTitle: "羽标", action: nil, keyEquivalent: "")
    let main = NSMenu()
    main.addItem(withTitle: "隐藏羽标", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
    main.addItem(
      withTitle: "关闭窗口", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
    main.addItem(
      withTitle: "退出羽标", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    item.submenu = main
    let edit = NSMenu(title: "编辑")
    for (label, selector, key) in [
      ("剪切", "cut:", "x"), ("复制", "copy:", "c"), ("粘贴", "paste:", "v"), ("全选", "selectAll:", "a"),
    ] {
      edit.addItem(withTitle: label, action: NSSelectorFromString(selector), keyEquivalent: key)
    }
    menu.addItem(withTitle: "编辑", action: nil, keyEquivalent: "").submenu = edit
    NSApp.mainMenu = menu
    doc.openDraft()
    window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 1120, height: 750),
      styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false
    )
    window.delegate = self
    window.title = "羽标 · 光标工作室"
    window.isReleasedWhenClosed = false
    window.contentView = NSHostingView(rootView: Studio(doc: doc))
    window.contentMinSize = NSSize(width: 925, height: 620)
    window.center()
    window.setFrameAutosaveName("PlumeEditor")
    window.makeKeyAndOrderFront(nil)
    NSApp.activate(ignoringOtherApps: true)
  }
  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
  private func mayClose() -> Bool {
    if let sheet = window.attachedSheet {
      sheet.makeKeyAndOrderFront(nil)
      NSSound.beep()
      return false
    }
    if doc.activity != nil {
      NSSound.beep()
      return false
    }
    do {
      try doc.flush()
      if !doc.needsSaveWarning { return true }
    } catch {
      if !doc.needsSaveWarning { return true }
      doc.draftError = error.localizedDescription
    }
    let alert = NSAlert()
    alert.messageText = "最新修改尚未保存"
    alert.informativeText = (doc.draftError ?? "无法写入草稿。") + " 继续退出会丢失尚未保存的修改。"
    alert.addButton(withTitle: "返回编辑")
    alert.addButton(withTitle: "放弃修改并退出")
    return alert.runModal() == .alertSecondButtonReturn
  }
  private var closeApproved = false
  func windowShouldClose(_ sender: NSWindow) -> Bool {
    closeApproved = mayClose()
    return closeApproved
  }
  func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
    (closeApproved || mayClose()) ? .terminateNow : .terminateCancel
  }
}
let app = NSApplication.shared
if CommandLine.arguments.contains("--diagnose") {
  guard let registry = Registry() else {
    print("无法读取系统光标")
    exit(2)
  }
  let engine = Engine(store: registry, backup: backupURL)
  print("系统自定指针颜色", PointerSettings.customized ? "开启" : "未检测到")
  print("恢复备份", engine.active ? "存在" : "无")
  do {
    let draft = try Theme.load(draftURL)
    print("草稿点缀", draft.base.accentEnabled ? "开启" : "关闭")
    let mismatched = engine.mismatches(draft)
    print(
      "与当前草稿像素一致的登记项", Engine.targets.count - mismatched.count, "/", Engine.targets.count,
      "（草稿可能尚未应用）")
    if engine.active {
      let original = try engine.originals()
      print(
        "与初始备份一致的登记项", original.filter { $0.1.matches(registry.get($0.0)) }.count, "/",
        original.count)
    }
    if let arrow = registry.capture(Role.all[0].key) { print("已登记箭头", arrow.size) }
    if let current = NSCursor.currentSystem { print("屏幕当前光标（可能不是箭头）", current.image.size) }
    if PointerSettings.customized { print(PointerSettings.guidance) }
    exit(0)
  } catch {
    print(error.localizedDescription)
    exit(1)
  }
}
if CommandLine.arguments.contains("--restore") {
  guard let registry = Registry() else { exit(2) }
  do {
    try Engine(store: registry, backup: backupURL).restore()
    print("已恢复")
    exit(0)
  } catch {
    print(error.localizedDescription)
    exit(1)
  }
}
let delegate = Delegate()
app.setActivationPolicy(.regular)
app.delegate = delegate
app.run()
