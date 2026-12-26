import SwiftUI

let app = NSApplication.shared
func check(_ pass: Bool, _ message: String = #function) { if !pass { fatalError(message) } }
func rejects(_ f: () throws -> Void) {
  do {
    try f()
    fatalError("expected rejection")
  } catch { print("Expected:", error.localizedDescription) }
}
let languageCenter = LanguageCenter.shared
let storedPreference = UserDefaults.standard.string(forKey: LanguageCenter.key)
check(LanguageChoice.system.resolved(["en-US", "zh-Hans"]) == .english)
check(LanguageChoice.system.resolved(["zh-HK", "en-US"]) == .chinese)
check(LanguageChoice.system.resolved(["zh_CN"]) == .chinese)
check(LanguageChoice.system.resolved(["fr", "zh-Hans-CN"]) == .chinese)
check(LanguageChoice.system.resolved(["fr", "it"]) == .english)
check(LanguageChoice.chinese.resolved(["en"]) == .chinese)
check(LanguageChoice.english.resolved(["zh"]) == .english)
func placeholders(_ s: String) -> [String] {
  let regex = try! NSRegularExpression(pattern: "\\{[0-9]+\\}")
  return regex.matches(in: s, range: NSRange(s.startIndex..., in: s)).map {
    (s as NSString).substring(with: $0.range)
  }.sorted()
}
for language in AppLanguage.allCases {
  let words = LocalText.tables[language]!
  check(
    Set(words.keys) == Set(Phrase.allCases.map(\.rawValue)),
    "Missing localization keys for " + language.rawValue)
  for (key, word) in words {
    check(!word.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, key)
    check(placeholders(word) == placeholders(LocalText.tables[.english]![key]!), key)
    if language == .english {
      check(word.range(of: "[一-龥]", options: .regularExpression) == nil, key)
    }
  }
}
print("Checked", Phrase.allCases.count, "labels per language")
let ids = Role.all.map(\.id)
let originalKeys = Role.all.map(\.key)
for choice in [LanguageChoice.english, .chinese, .english] {
  languageCenter.choose(choice, persist: false)
  let english = choice == .english
  check(tr(.appName) == (english ? "PlumeStudio" : "羽标"))
  check(Role.find(0).name == (english ? "Arrow" : "标准箭头"))
  check(Role.all.map(\.id) == ids && Role.all.map(\.key) == originalKeys)
  check(Set(Role.all.map(\.name)).count == 42)
  for role in Role.all {
    for l in AppLanguage.allCases {
      let query = LocalText.string(role.title, in: l)
      check(
        Role.filtered(query, onlyEdited: false, edits: []).flatMap { $0.1 }.contains(role), query)
    }
  }
  check(tr(.matches, 3, 44).contains("3 / 44"))
  check(Activity.restore.label == (english ? "Restoring cursors…" : "正在恢复光标"))
  check(Document.Audit.checked(["a"]).summary == (english ? "1 change" : "1 项变化"))
  check(Document.Audit.checked(["a", "b"]).summary == (english ? "2 changes" : "2 项变化"))
  check(readableError(CocoaError(.fileReadNoPermission)) == tr(.accessDenied))
  check(readableError(Failure(tr(.incomplete))) == tr(.incomplete))
  check(PointerSettings.guidance == tr(.guidance))
}
languageCenter.choose(.chinese, persist: false)
let dir = URL(fileURLWithPath: "build").appendingPathComponent(UUID().uuidString)
try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
let fixture = dir.appendingPathComponent("sample.json")
let backup = dir.appendingPathComponent("backup.plist")
let theme = Theme()
check(Role.all.count == 42 && Engine.keys.count == 44)
for p in Palette.sets {
  let t = Theme(base: p)
  var tiles = Set<Data>()
  for r in Role.all {
    let image = t.render(r, 64)
    let bytes = image.pixels
    check(bytes.contains(255), r.name)
    tiles.insert(bytes)
    let s = t.cursor(r)
    check(s.point.x >= 0 && s.point.x < s.size.width && s.point.y >= 0 && s.point.y < s.size.height)
  }
  check(tiles.count == 42, "identical icons \(tiles.count)")
}
var sample = theme
sample.base.opacity = 0.5
let pixels = sample.render(Role.all[0], 64).pixels
check(stride(from: 3, to: pixels.count, by: 4).map { pixels[$0] }.max()! <= 128)
sample.local[13] = Palette.sets[1]
sample.stamps[1] = Stamp(png: theme.render(Role.all[0], 128).pngData!)
sample.points[1] = CGPoint(x: 4, y: 3)
try JSONEncoder().encode(sample).write(to: fixture)
let back = try Theme.load(fixture)
check(back == sample)
check(
  back.render(Role.all[1], 64).pixels == Theme(base: Palette.sets[1]).render(Role.all[1], 64).pixels
)
sample.base.size = -5
try JSONEncoder().encode(sample).write(to: fixture)
rejects { _ = try Theme.load(fixture) }
check(Stamp(png: Data([0, 1])).bitmap == nil)

final class Fake: CursorStore {
  var colorsCustomized = false
  var values = Dictionary(
    uniqueKeysWithValues: Engine.targets.map { ($0.0, Theme(base: Palette.sets[1]).cursor($0.1)) })
  var failures = Set<Int>()
  var dropped = Set<Int>()
  var writes = 0
  func get(_ key: String) -> Snapshot? { values[key] }
  func put(_ key: String, _ value: Snapshot) -> Bool {
    writes += 1
    if failures.contains(writes) { return false }
    if !dropped.contains(writes) { values[key] = value }
    return true
  }
}
var sameColor = theme
sameColor.base.accent = sameColor.base.ink
check(sameColor.render(.find(42), 64).pixels != sameColor.render(.find(43), 64).pixels)
var plain = theme
plain.base.accentEnabled = false
var different = plain
different.base.accent = 0xFF0000
for r in Role.all { check(plain.render(r, 64).pixels == different.render(r, 64).pixels) }
check(plain.render(Role.all[0], 64).pixels != theme.render(Role.all[0], 64).pixels)
check(Set(Role.all.map { plain.render($0, 64).pixels }).count == 42)
plain.local[13] = Palette()
try JSONEncoder().encode(plain).write(to: fixture)
let saved = try Theme.load(fixture)
check(!saved.base.accentEnabled && saved.style(Role.all[1]).accentEnabled)
plain.base.accentEnabled = true
check(plain.base == theme.base)
let store = Fake()
let before = store.values
func restored() -> Bool { before.allSatisfy { $0.value.matches(store.values[$0.key]) } }
let engine = Engine(store: store, backup: backup)
store.colorsCustomized = true
rejects { try engine.apply(theme) }
check(store.writes == 0 && !engine.active)
store.colorsCustomized = false
store.values[Role.all[0].key] = nil
rejects { try engine.apply(theme) }
check(store.writes == 0)
store.values = before
store.failures = [6]
rejects { try engine.apply(theme) }
check(restored() && !engine.active)
store.dropped = [store.writes + 3]
rejects { try engine.apply(theme) }
check(restored() && !engine.active)
store.failures = [store.writes + 4, store.writes + 5]
rejects { try engine.apply(theme) }
check(!restored() && engine.active)
try Engine(store: store, backup: backup).restore()
check(restored() && !engine.active)
try engine.apply(theme)
check(engine.mismatches(theme).isEmpty)
store.values[Role.all[1].key] = before[Role.all[1].key]
check(engine.mismatches(theme) == [Role.all[1].key])
try engine.apply(back)
check(engine.active && !restored())
store.colorsCustomized = true
rejects { try engine.apply(theme) }
check(engine.active && !restored())
try engine.restore()
store.colorsCustomized = false
check(restored() && !engine.active)
var invisible = theme
invisible.stamps[0] = Stamp(png: canvas(32).makeImage()!.pngData!)
rejects { try engine.apply(invisible) }
check(!engine.active)
if let r = Registry() {
  let data = try Engine(store: r, backup: backup).prepare()
  print("Read-only system backup:", data.count)
} else {
  print("No live system connection")
}
var grid = GridImage(theme, Role.all[0])
grid.data = Data(count: 4096)
check(!grid.visible)
grid.stroke(.zero, CGPoint(x: 31, y: 31), 0x55FF44, width: 1)
for n in 0..<32 { check(grid.data[(32 * n + n) * 4] == 0x55) }
grid.stroke(.zero, CGPoint(x: 12, y: 12), nil, width: 3)
check(grid.data[3] == 0 && grid.visible)
grid.stroke(CGPoint(x: 25, y: 2), CGPoint(x: 25, y: 2), 0xDDBBAA, width: 1)
let image = Stamp(png: grid.cg.pngData!).bitmap!
check(image.pixels == grid.data)
let document = Document(draft: fixture, backup: backup, makeStore: { nil }, customColors: { false })
document.allowSave = false
document.theme = back
document.step(false)
check(document.theme == theme)
document.step(true)
check(document.theme == back)
document.step(false)
let host = NSHostingView(rootView: Studio(doc: document))
let window = NSWindow(
  contentRect: NSRect(x: 0, y: 0, width: 1050, height: 720), styleMask: [.titled],
  backing: .buffered, defer: false)
window.appearance = NSAppearance(named: .aqua)
window.contentView = host
window.displayIfNeeded()
RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.4))
host.layoutSubtreeIfNeeded()
let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds)!
host.cacheDisplay(in: host.bounds, to: rep)
try rep.representation(using: .png, properties: [:])!.write(
  to: URL(fileURLWithPath: "build/UI.png"))
print("OK", host.bounds)
func zones(_ view: NSView) -> [HoverZone.Zone] {
  if let z = view as? HoverZone.Zone { return [z] }
  return view.subviews.flatMap(zones)
}
let regions = zones(host)
print("Hover regions", regions.map { $0.bounds.size })
check(regions.count == 7 && regions.allSatisfy { $0.bounds.width > 90 && $0.bounds.height > 50 })
check(regions.filter { $0.pressed != nil }.count == 1)
check(Set(regions.map { $0.normal.image.tiffRepresentation! }).count == 6)
func captureUI(
  _ name: String, _ appearance: NSAppearance.Name, _ w: CGFloat, _ h: CGFloat,
  host: NSHostingView<Studio> = host
) throws {
  window.appearance = NSAppearance(named: appearance)
  window.setContentSize(NSSize(width: w, height: h))
  RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.2))
  host.layoutSubtreeIfNeeded()
  let out = host.bitmapImageRepForCachingDisplay(in: host.bounds)!
  host.cacheDisplay(in: host.bounds, to: out)
  try out.representation(using: .png, properties: [:])!.write(
    to: URL(fileURLWithPath: "build/" + name + ".png"))
  check(host.bounds.width <= w + 1 && host.bounds.height <= h + 1, "unexpected window size")
}
document.conflict = true
document.active = true
try captureUI("Compact", .aqua, 925, 620)
document.conflict = false
document.active = false
document.theme.base.accentEnabled = false
document.theme.base.opacity = 0.21
try captureUI("LowAlpha", .aqua, 1120, 750)
document.theme = theme
try captureUI("Dark", .darkAqua, 1120, 750)
let beforeSwitch = document.theme
let undoCount = document.undoStack.count
let redoCount = document.redoStack.count
languageCenter.choose(.english, persist: false)
try captureUI("UI-en", .aqua, 1050, 720)
try captureUI("Dark-en", .darkAqua, 1120, 750)
document.active = true
document.conflict = true
try captureUI("Compact-en", .aqua, 925, 620)
let longHost = NSHostingView(rootView: Studio(doc: document, initialRole: 35))
window.contentView = longHost
try captureUI("LongName-en", .aqua, 925, 620, host: longHost)
window.contentView = host
document.active = false
document.conflict = false
check(
  document.theme == beforeSwitch && document.undoStack.count == undoCount
    && document.redoStack.count == redoCount)
check(zones(host).count == 7)
languageCenter.choose(.chinese, persist: false)
try captureUI("Returned-zh", .aqua, 1050, 720)
window.appearance = NSAppearance(named: .aqua)
let editor = NSHostingView(rootView: PixelEditor(document, Role.all[0]))
window.contentView = editor
window.setContentSize(editor.fittingSize)
RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.15))
editor.layoutSubtreeIfNeeded()
let shot = editor.bitmapImageRepForCachingDisplay(in: editor.bounds)!
editor.cacheDisplay(in: editor.bounds, to: shot)
try shot.representation(using: .png, properties: [:])!.write(
  to: URL(fileURLWithPath: "build/Draw.png"))
languageCenter.choose(.english, persist: false)
RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.18))
editor.layoutSubtreeIfNeeded()
let englishShot = editor.bitmapImageRepForCachingDisplay(in: editor.bounds)!
editor.cacheDisplay(in: editor.bounds, to: englishShot)
try englishShot.representation(using: .png, properties: [:])!.write(
  to: URL(fileURLWithPath: "build/Draw-en.png"))
languageCenter.choose(.chinese, persist: false)
var tiny = theme
var dot = grid
dot.data = Data(count: 4096)
dot.stroke(.zero, .zero, 0xffffff, width: 1)
tiny.stamps[0] = Stamp(png: dot.cg.pngData!)
rejects { try engine.apply(tiny) }
check(!engine.active)
let valid = try engine.prepare()
let archived = try PropertyListDecoder().decode([Record].self, from: valid)
let broken = try PropertyListEncoder().encode(Array(archived.dropLast()))
try broken.write(to: backup)
let oldCount = store.writes
rejects { try engine.apply(theme) }
rejects { try engine.restore() }
check(store.writes == oldCount && engine.active)

// Explicitly isolate draft I/O, system writes, and delayed verifications.
func waitUntil(_ label: String, _ test: () -> Bool) {
  let limit = Date(timeIntervalSinceNow: 20)
  while !test(), Date() < limit { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.015)) }
  check(test(), label)
}
check(Role.filtered("竖排", onlyEdited: false, edits: []).first?.1.first?.id == 26)
check(Role.filtered("zoom", onlyEdited: false, edits: []).flatMap { $0.1 }.count == 2)
check(Role.filtered("窗口边缘", onlyEdited: false, edits: []).flatMap { $0.1 }.count == 12)
check(Role.filtered("", onlyEdited: true, edits: [38]).first?.1.first?.id == 38)
check(Role.filtered("无匹配项", onlyEdited: false, edits: []).isEmpty)
let arrow = Role.find(0)
let noOp = Document(draft: fixture, backup: backup)
noOp.allowSave = false
noOp.theme.base.ink = 123
noOp.step(false)
noOp.beginGesture()
noOp.theme.base.size = 44
noOp.theme.base.size = 32
noOp.endGesture()
check(!noOp.display.canUndo && noOp.display.canRedo)
noOp.step(true)
check(noOp.theme.base.ink == 123)
noOp.theme = theme
check(noOp.display.edits.isEmpty)
noOp.theme.base.opacity = 0.21
check(noOp.node(arrow).thumb.opacity == 1 && noOp.node(arrow).style.opacity == 0.21)
var geometry = Theme()
for n in 20...64 {
  geometry.base.size = Double(n)
  for x in 0..<n {
    geometry.setHotspot(arrow, x: x, y: n - 1 - x)
    check(geometry.hotspot(arrow) == CGPoint(x: x, y: n - 1 - x), "hotspot rounding at \(n),\(x)")
  }
}
var independent = theme
independent.points[0] = CGPoint(x: 7, y: 15)
check(PreviewArt(theme, arrow) == PreviewArt(independent, arrow))
check(PointerKey(theme, arrow) != PointerKey(independent, arrow))
MainActor.assumeIsolated {
  check(
    PreviewCache.image(PreviewArt(theme, arrow), 50)
      === PreviewCache.image(PreviewArt(independent, arrow), 50))
}
let zone = HoverZone.Zone()
zone.configure(PointerKey(theme, arrow), nil)
let previous = zone.normal
zone.configure(PointerKey(theme, arrow), nil)
check(zone.normal === previous)
zone.configure(PointerKey(independent, arrow), nil)
check(zone.normal.hotSpot == CGPoint(x: 7, y: 15))
independent.base.accentEnabled = false
let disabled = PreviewArt(independent, arrow)
independent.base.accent = 0x010203
check(disabled == PreviewArt(independent, arrow))
independent.stamps[0] = Stamp(png: grid.cg.pngData!)
let fixedImage = PreviewArt(independent, arrow)
independent.base.ink = 12
check(fixedImage == PreviewArt(independent, arrow))
for size in [20, 32, 47, 64] {
  for alpha in [0.2, 0.51, 1.0] {
    independent.base.opacity = alpha
    let thumbnail = sampleStamp(grid.cg, side: size, opacity: alpha)
    let final = independent.render(arrow, size)
    check(thumbnail.sufficientlyVisible == final.sufficientlyVisible, "alpha check")
  }
}
var session = PaintSession(grid)
session.clear()
check(!session.drawing.visible)
session.paint(.zero, color: 0xff0022, width: 1)
session.paint(CGPoint(x: 30, y: 30), color: 0xff0022, width: 1)
session.finish()
let line = session.drawing
session.step(false)
check(!session.drawing.visible)
session.step(true)
check(session.drawing == line)
session.step(false)
session.step(false)
check(session.drawing == grid)
session.paint(.zero, color: 0x112233, width: 2)
check(!session.canRedo)

let tempDraft = dir.appendingPathComponent("local.json")
let d = Document(draft: tempDraft, backup: backup, makeStore: { nil }, customColors: { false })
d.theme.base.ink = 0
d.theme.base.accentEnabled = false
d.beginGesture()
for i in 20...60 { d.theme.base.size = Double(i) }
d.endGesture()
check(d.undoStack.count == 3)
d.step(false)
check(d.theme.base.size == 32 && !d.theme.base.accentEnabled)
d.step(false)
check(d.theme.base.accentEnabled && d.theme.base.ink == 0)
d.step(true)
d.theme.stamps[0] = independent.stamps[0]
d.theme.points[0] = CGPoint(x: 12, y: 19)
d.theme.local[0] = Palette.sets[3]
d.follow(arrow)
check(d.theme.local[0] == nil && d.theme.stamps[0] != nil && d.theme.points[0] != nil)
d.resetImage(arrow)
check(!d.theme.customIDs.contains(0))
d.step(false)
check(d.theme.stamps[0] != nil)
d.enqueueSave()
d.theme = back
try d.flush()
let latest = try Theme.load(tempDraft)
check(latest == back && !d.dirty)
let reopened = Document(draft: tempDraft, backup: backup)
reopened.openDraft()
waitUntil("reopen") { reopened.activity == nil }
check(reopened.theme == back && !reopened.dirty && reopened.undoStack.isEmpty)
reopened.theme.base.ink = 0x0ff0f0
waitUntil("autosave") { !reopened.dirty }
let autosaved = try Theme.load(tempDraft)
check(autosaved == reopened.theme)
let damaged = Data("corrupt".utf8)
try damaged.write(to: tempDraft)
let safe = Document(draft: tempDraft, backup: backup)
safe.openDraft()
waitUntil("protect") { safe.activity == nil }
check(!safe.allowSave && safe.draftError != nil)
safe.theme = back
try safe.flush()
let preserved = try Data(contentsOf: tempDraft)
check(preserved == damaged)

let copy = dir.appendingPathComponent("exported.json")
safe.export(nil, to: copy)
waitUntil("export protected draft") { safe.activity == nil }
let exported = try Theme.load(copy)
check(exported == safe.theme && !safe.needsSaveWarning)
safe.theme.base.size = 59
check(safe.needsSaveWarning)
safe.export(arrow, to: dir.appendingPathComponent("arrow.png"))
waitUntil("png") { safe.activity == nil }
check(safe.needsSaveWarning)
let newBackup = dir.appendingPathComponent("async.plist")
let mock = Fake()
var available = true
var colorConflict = false
let control = Document(
  draft: tempDraft, backup: newBackup, makeStore: { available ? mock : nil },
  customColors: { colorConflict })
control.allowSave = false
control.system(true)
check(control.activity == .apply)
control.system(false)
waitUntil("apply") { control.activity == nil }
check(control.active && control.audit == .checked([]))
let countAfterApply = mock.writes
let restoredWindow = Document(
  draft: tempDraft, backup: newBackup, makeStore: { mock }, customColors: { false })
restoredWindow.allowSave = false
restoredWindow.refresh()
check(!restoredWindow.checking && restoredWindow.audit == .unknown)
restoredWindow.refresh(force: true)
waitUntil("check existing draft after relaunch") { !restoredWindow.checking }
check(restoredWindow.applied == nil && restoredWindow.systemLabel == "草稿与登记一致")
restoredWindow.theme.base.size = 39
check(restoredWindow.audit == .unknown)
restoredWindow.refresh(force: true)
waitUntil("changed draft") { !restoredWindow.checking }
check(restoredWindow.systemLabel == "44 项不同")
restoredWindow.refresh(force: true)
restoredWindow.theme = theme
RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.1))
check(restoredWindow.audit == .unknown && mock.writes == countAfterApply)

control.theme = invisible
control.system(true)
waitUntil("reject before writing") { control.activity == nil && !control.checking }
check(control.applied == theme && control.active && mock.writes == countAfterApply)
control.theme = theme
available = false
control.refresh(force: true)
waitUntil("failure") { !control.checking }
check(control.audit == .unavailable && control.systemLabel != "已登记")
available = true
mock.values[arrow.key] = nil
control.refresh(force: true)
waitUntil("read error") { !control.checking }
check(control.audit == .unavailable)
mock.values[arrow.key] = before[arrow.key]
control.refresh(force: true)
waitUntil("lost slot") { !control.checking }
check(control.audit == .checked([arrow.key]))
control.theme = back
check(control.systemLabel == "修改未应用")
colorConflict = true
control.system(true)
check(control.conflict && control.active)
control.system(false)
waitUntil("restore") { control.activity == nil }
check(!control.active && control.applied == nil && control.audit == .unknown)
print("All checks passed • search, editor, geometry, cache, history, draft, async recovery")

let savedData = try JSONEncoder().encode(back)
languageCenter.choose(.english, persist: false)
let migrated = try JSONDecoder().decode(Theme.self, from: savedData)
check(migrated == back)
check(safe.draftError?.contains("Autosave is paused") == true)
let englishFail = Document(
  draft: fixture, backup: backup, makeStore: { nil }, customColors: { false })
englishFail.allowSave = false
englishFail.system(true)
waitUntil("localized background error") { englishFail.activity == nil }
check(englishFail.message == tr(.noService))
languageCenter.choose(.chinese, persist: false)
check(safe.draftError?.contains("自动保存已暂停") == true)
check(storedPreference == UserDefaults.standard.string(forKey: LanguageCenter.key))
print("Both languages verified without changing the saved preference")
