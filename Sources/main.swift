import SwiftUI

final class Delegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
  let doc = Document()
  var window: NSWindow!
  @objc private func languageChanged() {
    window?.title = tr(.windowName)
    // Rebuild the native menu outside the current menu action.
    DispatchQueue.main.async { [weak self] in self?.installMenu() }
  }
  @objc private func systemLocaleChanged() {
    DispatchQueue.main.async {
      if LanguageCenter.shared.choice == .system {
        LanguageCenter.shared.choose(.system, persist: false)
      }
    }
  }
  @objc private func changeLanguage(_ sender: NSMenuItem) {
    guard let code = sender.representedObject as? String,
      let choice = LanguageChoice(rawValue: code)
    else { return }
    LanguageCenter.shared.choose(choice)
  }
  private func installMenu() {

    let menu = NSMenu()
    let item = menu.addItem(withTitle: tr(.appName), action: nil, keyEquivalent: "")
    let main = NSMenu(title: tr(.appName))
    let languages = NSMenu(title: tr(.language))
    for choice in LanguageChoice.allCases {
      let row = languages.addItem(
        withTitle: choice.title, action: #selector(changeLanguage(_:)), keyEquivalent: "")
      row.target = self
      row.representedObject = choice.rawValue
      row.state = LanguageCenter.shared.choice == choice ? .on : .off
    }
    main.addItem(withTitle: tr(.language), action: nil, keyEquivalent: "").submenu = languages
    main.addItem(.separator())
    main.addItem(
      withTitle: tr(.menuHide), action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
    main.addItem(
      withTitle: tr(.menuClose), action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
    main.addItem(
      withTitle: tr(.menuQuit), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    item.submenu = main
    let edit = NSMenu(title: tr(.menuEdit))
    for (label, selector, key) in [
      (tr(.cut), "cut:", "x"), (tr(.copy), "copy:", "c"), (tr(.paste), "paste:", "v"),
      (tr(.selectAll), "selectAll:", "a"),
    ] {
      edit.addItem(withTitle: label, action: NSSelectorFromString(selector), keyEquivalent: key)
    }
    menu.addItem(withTitle: tr(.menuEdit), action: nil, keyEquivalent: "").submenu = edit
    NSApp.mainMenu = menu
  }
  func applicationDidFinishLaunching(_ notification: Notification) {
    installMenu()
    NotificationCenter.default.addObserver(
      self, selector: #selector(languageChanged), name: .plumeLanguageChanged, object: nil)
    NotificationCenter.default.addObserver(
      self, selector: #selector(systemLocaleChanged),
      name: NSLocale.currentLocaleDidChangeNotification, object: nil)
    doc.openDraft()
    window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 1120, height: 750),
      styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false
    )
    window.delegate = self
    window.title = tr(.windowName)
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
      doc.reportDraftFailure(error)
    }
    let alert = NSAlert()
    alert.messageText = tr(.quitTitle)
    alert.informativeText = (doc.draftError ?? tr(.cannotSaveDraft)) + " " + tr(.quitDetail)
    alert.addButton(withTitle: tr(.returnToEditor))
    alert.addButton(withTitle: tr(.quitDiscard))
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
if let index = CommandLine.arguments.firstIndex(of: "--language") {
  guard CommandLine.arguments.indices.contains(index + 1),
    let choice = LanguageChoice(rawValue: CommandLine.arguments[index + 1])
  else {
    print(tr(.cliUsage))
    exit(64)
  }
  LanguageCenter.shared.choose(choice, persist: false)
}
let app = NSApplication.shared
if CommandLine.arguments.contains("--diagnose") {
  guard let registry = Registry() else {
    print(tr(.readFailed))
    exit(2)
  }
  let engine = Engine(store: registry, backup: backupURL)
  print(tr(.customPointerColors), PointerSettings.customized ? tr(.enabled) : tr(.notFound))
  print(tr(.recoveryBackup), engine.active ? tr(.exists) : tr(.absent))
  do {
    let draft = try Theme.load(draftURL)
    print(tr(.draftAccent), draft.base.accentEnabled ? tr(.enabled) : tr(.disabled))
    let mismatched = engine.mismatches(draft)
    print(
      tr(.draftMatch), Engine.targets.count - mismatched.count, "/", Engine.targets.count,
      tr(.notApplied))
    if engine.active {
      let original = try engine.originals()
      print(
        tr(.backupMatch), original.filter { $0.1.matches(registry.get($0.0)) }.count, "/",
        original.count)
    }
    if let arrow = registry.capture(Role.all[0].key) { print(tr(.registeredArrow), arrow.size) }
    if let current = NSCursor.currentSystem { print(tr(.livePointer), current.image.size) }
    if PointerSettings.customized { print(PointerSettings.guidance) }
    exit(0)
  } catch {
    print(readableError(error))
    exit(1)
  }
}
if CommandLine.arguments.contains("--restore") {
  guard let registry = Registry() else {
    print(tr(.readFailed))
    exit(2)
  }
  do {
    try Engine(store: registry, backup: backupURL).restore()
    print(tr(.restored))
    exit(0)
  } catch {
    print(readableError(error))
    exit(1)
  }
}
let delegate = Delegate()
app.setActivationPolicy(.regular)
app.delegate = delegate
app.run()
