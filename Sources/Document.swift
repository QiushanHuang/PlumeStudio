import SwiftUI
import UniformTypeIdentifiers

let dataRoot = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
  .appendingPathComponent("PlumeStudio")
let backupURL = dataRoot.appendingPathComponent("Before.plist")
let draftURL = dataRoot.appendingPathComponent("Draft.json")

// The window owns all edits. Only the serial file queue writes draft snapshots.
enum Activity: String {
  case open = "正在读取主题"
  case export = "正在导出"
  case apply = "正在应用光标"
  case restore = "正在恢复光标"
}

// Each row observes just the values it renders. A point drag must not rebuild
// the sidebar, color controls, or the other 41 glyphs.
@Observable final class RoleDisplay {
  var style = Palette()
  var stamp: Stamp?
  var point: CGPoint?
  var local = false
  var thumb = Palette()
  func image(_ role: Role, thumbnail: Bool = false) -> Theme {
    var t = Theme(base: thumbnail ? thumb : style)
    t.stamps[role.id] = stamp
    return t
  }
  func pointer(_ role: Role) -> Theme {
    var t = image(role)
    t.points[role.id] = point
    return t
  }
}
@Observable final class Display {
  let roles = Dictionary(uniqueKeysWithValues: Role.all.map { ($0.id, RoleDisplay()) })
  var base = Palette()
  var edits = Set<Int>()
  var canUndo = false
  var canRedo = false
  var differs = false
  var heldTheme: Theme?
  var dragging: Bool { heldTheme != nil }
  func update(_ previous: Theme, _ theme: Theme) {
    if base != theme.base { base = theme.base }
    let ids = theme.customIDs
    let touched = edits.union(ids)
    if edits != ids { edits = ids }
    let baseChanged = previous.base != theme.base
    for r in Role.all {
      if !baseChanged && !touched.contains(r.id) { continue }
      let node = roles[r.id]!
      let style = theme.style(r)
      if style != node.style { node.style = style }
      if !dragging {
        var icon = style
        icon.size = 32
        icon.opacity = 1
        if !r.hasArrow { icon.shape = 0 }
        if !icon.accentEnabled { icon.accent = 0 }
        if node.thumb != icon { node.thumb = icon }
      }
      let stamp = theme.stamps[r.id]
      if node.stamp != stamp { node.stamp = stamp }
      let local = theme.local[r.id] != nil
      if local != node.local { node.local = local }
      if node.point != theme.points[r.id] { node.point = theme.points[r.id] }
    }
  }
}
final class Document: ObservableObject {
  let display = Display()
  func node(_ role: Role) -> RoleDisplay { display.roles[role.id]! }
  var theme = Theme() {
    didSet {
      guard oldValue != theme else { return }
      display.update(oldValue, theme)
      updateDifference()
      // A manual check after relaunch is valid only for that exact draft.
      if applied == nil && (checking || audit != .unknown) {
        cancelAudit()
        audit = .unknown
      }
      guard !loading else { return }
      if !replaying && gestureStart == nil {
        undoStack.append(oldValue)
        trimHistory()
        redoStack.removeAll(keepingCapacity: true)
      }
      syncHistoryButtons()
      revision &+= 1
      dirty = true
      if gestureStart == nil { scheduleSave() }
    }
  }
  private var gestureStart: Theme?
  private var wasDirty = false
  private func syncHistoryButtons() {
    if display.canUndo != !undoStack.isEmpty { display.canUndo = !undoStack.isEmpty }
    if display.canRedo != !redoStack.isEmpty { display.canRedo = !redoStack.isEmpty }
  }
  private var replaying = false
  private var loading = false
  private(set) var undoStack = [Theme]()
  private(set) var redoStack = [Theme]()
  private func trimHistory() {
    if undoStack.count > 40 { undoStack.removeFirst() }
    // Budget unique image bytes. Many consecutive edits share their stamp data.
    guard undoStack.count > 1 else { return }
    var seen = Set<Stamp>()
    var bytes = 0
    for i in undoStack.indices.reversed() {
      for stamp in undoStack[i].stamps.values where seen.insert(stamp).inserted {
        bytes += stamp.png.count
      }
      if bytes > 48 * 1024 * 1024 && i < undoStack.count - 1 {
        undoStack.removeFirst(i + 1)
        break
      }
    }
  }
  func beginGesture() {
    guard gestureStart == nil else { return }
    saveTask?.cancel()
    gestureStart = theme
    wasDirty = dirty
    display.heldTheme = theme
  }
  func endGesture() {
    guard let start = gestureStart else { return }
    gestureStart = nil
    display.heldTheme = nil
    if start != theme {
      display.update(start, theme)
      undoStack.append(start)
      trimHistory()
      redoStack.removeAll(keepingCapacity: true)
    } else {
      dirty = wasDirty
    }
    syncHistoryButtons()
    if dirty { scheduleSave() }
  }
  func step(_ forward: Bool) {
    endGesture()
    replaying = true
    defer {
      replaying = false
      syncHistoryButtons()
    }
    if forward, let next = redoStack.popLast() {
      undoStack.append(theme)
      theme = next
    }
    if !forward, let last = undoStack.popLast() {
      redoStack.append(theme)
      theme = last
    }
  }

  @Published var message: String?
  @Published var activity: Activity?
  @Published var draftError: String?
  @Published var active: Bool
  @Published var applied: Theme? { didSet { updateDifference() } }
  private func updateDifference() {
    let changed = applied != nil && applied != theme
    if display.differs != changed { display.differs = changed }
  }
  @Published var conflict: Bool
  @Published private(set) var audit: Audit = .unknown
  @Published var checking = false
  enum Audit: Equatable {
    case unknown, unavailable
    case checked([String])
    var summary: String {
      switch self {
      case .unknown: return "有恢复备份"
      case .unavailable: return "无法核验"
      case .checked(let changed): return changed.isEmpty ? "已登记" : "\(changed.count) 项变化"
      }
    }
  }
  var systemLabel: String {
    if conflict { return "颜色冲突" }
    if checking { return "正在检查" }
    if display.differs { return "修改未应用" }
    if !active { return "仅预览" }
    if applied == nil, case .checked(let changed) = audit {
      return changed.isEmpty ? "草稿与登记一致" : "\(changed.count) 项不同"
    }
    return audit.summary
  }

  private let files = DispatchQueue(label: "local.qiushan.plume.files", qos: .utility)
  private let service = DispatchQueue(
    label: "local.qiushan.plume.registration", qos: .userInitiated)
  private let draft: URL
  private let backup: URL
  private let makeStore: () -> CursorStore?
  private let customColors: () -> Bool
  init(
    draft: URL = draftURL, backup: URL = backupURL,
    makeStore: @escaping () -> CursorStore? = { Registry() },
    customColors: @escaping () -> Bool = { PointerSettings.customized }
  ) {
    self.draft = draft
    self.backup = backup
    self.makeStore = makeStore
    self.customColors = customColors
    active = FileManager.default.fileExists(atPath: backup.path)
    conflict = customColors()
  }
  private(set) var dirty = false
  var allowSave = true
  private var saveTask: DispatchWorkItem?
  private var revision = 0
  private var lastSaved = 0
  func openDraft() {
    guard FileManager.default.fileExists(atPath: draft.path) else { return }
    activity = .open
    let url = draft
    files.async { [weak self] in
      let result = Result { try Theme.load(url) }
      DispatchQueue.main.async {
        guard let self else { return }
        self.activity = nil
        switch result {
        case .success(let loaded):
          self.loading = true
          self.theme = loaded
          self.loading = false
        case .failure(let error):
          self.allowSave = false
          self.draftError = "原草稿无法读取，自动保存已暂停。请另存主题。" + error.localizedDescription
          self.message = self.draftError
        }
      }
    }
  }
  private func scheduleSave() {
    guard allowSave else { return }
    saveTask?.cancel()
    let task = DispatchWorkItem { [weak self] in self?.enqueueSave() }
    saveTask = task
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.45, execute: task)
  }
  private static func write(_ snapshot: Theme, to url: URL) throws {
    try FileManager.default.createDirectory(
      at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.withoutEscapingSlashes]
    let data = try encoder.encode(snapshot)
    guard data.count <= Theme.maximumBytes else { throw Failure("主题文件过大，请缩小导入图片。") }
    try data.write(to: url, options: .atomic)
  }
  func enqueueSave() {
    guard dirty, allowSave, gestureStart == nil else { return }
    let url = draft
    let snapshot = theme
    let version = revision
    files.async { [weak self] in
      guard let self else { return }
      let result = Result { try Self.write(snapshot, to: url) }
      DispatchQueue.main.async {
        guard version == self.revision && version > self.lastSaved else { return }
        switch result {
        case .success:
          self.lastSaved = version
          self.dirty = false
          if self.draftError != nil { self.draftError = nil }
        case .failure(let error): self.draftError = "自动保存失败。" + error.localizedDescription
        }
      }
    }
  }
  // Close is the only point at which the main thread waits for the writer.
  func flush() throws {
    endGesture()
    saveTask?.cancel()
    guard dirty && allowSave else { return }
    let snapshot = theme
    try files.sync { try Self.write(snapshot, to: draft) }
    lastSaved = revision
    dirty = false
    if draftError != nil { draftError = nil }
  }

  private var auditTicket = 0
  private var auditDelay: DispatchWorkItem?
  private var lastCheck = Date.distantPast
  func quickCheck() {
    let hasConflict = customColors()
    if conflict != hasConflict { conflict = hasConflict }
    guard activity == nil else { return }
    let exists = FileManager.default.fileExists(atPath: backup.path)
    if active != exists { active = exists }
    if !active || conflict {
      cancelAudit()
      if !active && applied != nil { applied = nil }
      if audit != .unknown { audit = .unknown }
    }
  }
  private func cancelAudit() {
    auditDelay?.cancel()
    auditDelay = nil
    auditTicket &+= 1
    if checking { checking = false }
  }
  // React to activation and explicit checks, never poll the pointer.
  func refresh(force: Bool = false) {
    quickCheck()
    guard activity != .apply, activity != .restore, !conflict, !checking, active,
      force || applied != nil
    else { return }
    let reference = applied ?? theme
    guard force || (auditDelay == nil && Date().timeIntervalSince(lastCheck) > 5) else { return }
    cancelAudit()
    let ticket = auditTicket
    let factory = makeStore
    let path = backup
    checking = true
    service.async { [weak self] in
      let value: Audit = autoreleasepool {
        guard let store = factory() else { return .unavailable }
        let report = Engine(store: store, backup: path).inspection(reference)
        return report.readError ? .unavailable : .checked(report.changed)
      }
      DispatchQueue.main.async {
        guard let self, ticket == self.auditTicket else { return }
        self.checking = false
        self.lastCheck = Date()
        self.audit = value
      }
    }
  }
  func showPointerSettings() {
    let url = URL(
      string: "x-apple.systempreferences:com.apple.Accessibility-Settings.extension?Seeing_Display")!
    if !NSWorkspace.shared.open(url) { message = PointerSettings.guidance }
  }
  func system(_ applying: Bool) {
    guard activity == nil else { return }
    quickCheck()
    guard !applying || !conflict else {
      message = PointerSettings.guidance
      return
    }
    cancelAudit()
    activity = applying ? .apply : .restore
    let snapshot = theme
    let path = backup
    let factory = makeStore
    service.async { [weak self] in
      let result = Result { () throws -> Void in
        guard let store = factory() else { throw Failure("当前系统无法访问光标服务，仍可编辑与导出。") }
        let engine = Engine(store: store, backup: path)
        if applying { try engine.apply(snapshot) } else { try engine.restore() }
      }
      DispatchQueue.main.async {
        guard let self else { return }
        self.activity = nil
        self.quickCheck()
        switch result {
        case .success:
          self.applied = applying ? snapshot : nil
          self.audit = applying ? .checked([]) : .unknown
          if applying {
            let delayed = DispatchWorkItem { [weak self] in
              self?.auditDelay = nil
              self?.refresh(force: true)
            }
            self.auditDelay = delayed
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5, execute: delayed)
          }
        case .failure(let error):
          if applying && !(error is RegistrationFailure) && self.active && self.applied != nil {
            // Nothing was written. Keep tracking the previous registration.
            self.refresh(force: true)
          } else {
            self.applied = nil
            self.audit = .unknown
          }
          self.message = error.localizedDescription
        }
      }
    }
  }
  func choose(_ png: Bool, _ role: Role) {
    guard activity == nil else { return }
    let panel = NSOpenPanel()
    panel.allowedContentTypes = png ? [.png] : [.json]
    guard panel.runModal() == .OK, let url = panel.url else { return }
    load(url, role: png ? role : nil)
  }
  func load(_ url: URL, role: Role?) {
    guard activity == nil else { return }
    activity = .open
    let snapshot = theme
    files.async { [weak self] in
      let result = Result { () throws -> Theme in
        guard let role else { return try Theme.load(url) }
        let stamp = Stamp(png: try Theme.limited(url, 2_000_000))
        guard stamp.bitmap != nil else { throw Failure("请选择不超过 2 MB、长宽不超过 2048 像素的 PNG") }
        var edit = snapshot
        edit.stamps[role.id] = stamp
        edit.points[role.id] = nil
        return edit
      }
      DispatchQueue.main.async {
        guard let self else { return }
        self.activity = nil
        do {
          self.endGesture()
          self.theme = try result.get()
        } catch { self.message = "导入失败。" + error.localizedDescription }
      }
    }
  }
  private var exportedRevision: Int?
  var needsSaveWarning: Bool { dirty && revision != exportedRevision }
  func export(_ role: Role?) {
    guard activity == nil else { return }
    let panel = NSSavePanel()
    panel.allowedContentTypes = role == nil ? [.json] : [.png]
    panel.nameFieldStringValue = role.map { $0.name + ".png" } ?? "羽标主题.json"
    guard panel.runModal() == .OK, let url = panel.url else { return }
    export(role, to: url)
  }
  func export(_ role: Role?, to url: URL) {
    guard activity == nil else { return }
    let version = revision
    guard
      url.standardizedFileURL != backup.standardizedFileURL
        && url.standardizedFileURL != draft.standardizedFileURL
    else {
      message = "请选择其他位置，保留应用的恢复备份和草稿。"
      return
    }
    activity = .export
    let snapshot = theme
    files.async { [weak self] in
      let result = Result { () throws -> Void in
        if let role {
          guard let data = snapshot.render(role, snapshot.side(role) * 4).pngData else {
            throw Failure("生成 PNG 失败")
          }
          try data.write(to: url, options: .atomic)
        } else {
          try Self.write(snapshot, to: url)
        }
      }
      DispatchQueue.main.async {
        self?.activity = nil
        switch result {
        case .failure(let error): self?.message = error.localizedDescription
        case .success:
          if role == nil { self?.exportedRevision = version }
        }
      }
    }
  }
}
