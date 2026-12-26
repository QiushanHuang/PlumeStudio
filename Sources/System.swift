import AppKit
import ImageIO

struct Snapshot {
  var size = CGSize.zero
  var point = CGPoint.zero
  var count = 0
  var delay = 0.0
  var images = [CGImage]()
}

// Private ABI. Keep lookups optional so the editor can run without a registry.
// Arrow and text use the named graphics slots. Other roles are lazy CoreCursors.
final class Registry {
  typealias Read =
    @convention(c) (
      Int32, UnsafePointer<CChar>, UnsafeMutablePointer<CGSize>, UnsafeMutablePointer<CGPoint>,
      UnsafeMutablePointer<Int>, UnsafeMutablePointer<Double>,
      UnsafeMutablePointer<Unmanaged<CFArray>?>
    ) -> Int32
  typealias Write =
    @convention(c) (
      Int32, UnsafePointer<CChar>, Bool, Bool, CGSize, CGPoint, Int, Double, CFArray,
      UnsafeMutablePointer<Int32>
    ) -> Int32
  let read: Read
  let write: Write
  let connection: Int32
  private static let library = dlopen(
    "/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_LAZY)
  init?() {
    guard
      let lib = Self.library,
      let c = dlsym(lib, "CGSMainConnectionID"),
      let r = dlsym(lib, "CGSCopyRegisteredCursorImages"),
      let w = dlsym(lib, "CGSRegisterCursorWithImages")
    else { return nil }
    connection = unsafeBitCast(c, to: (@convention(c) () -> Int32).self)()
    read = unsafeBitCast(r, to: Read.self)
    write = unsafeBitCast(w, to: Write.self)
    if connection == 0 { return nil }
  }
  func capture(_ name: String) -> Snapshot? {
    var s = Snapshot()
    var array: Unmanaged<CFArray>?
    let code = read(connection, name, &s.size, &s.point, &s.count, &s.delay, &array)
    guard code == 0, let a = array?.takeRetainedValue() as? [CGImage], !a.isEmpty, s.count > 0,
      s.size.width > 0
    else { return nil }
    s.images = a
    return s
  }
}
extension Registry {
  typealias CoreRead =
    @convention(c) (
      Int32, Int32, UnsafeMutablePointer<Unmanaged<CFArray>?>, UnsafeMutablePointer<CGSize>,
      UnsafeMutablePointer<CGPoint>, UnsafeMutablePointer<Int>, UnsafeMutablePointer<Double>
    ) -> Int32
  func fallback(_ id: Int32) -> Snapshot? {
    guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CoreCursorCopyImages") else {
      return nil
    }
    var s = Snapshot()
    var array: Unmanaged<CFArray>?
    let code = unsafeBitCast(symbol, to: CoreRead.self)(
      connection, id, &array, &s.size, &s.point, &s.count, &s.delay)
    guard code == 0, let a = array?.takeRetainedValue() as? [CGImage], !a.isEmpty, s.count > 0,
      s.size.width > 0
    else { return nil }
    s.images = a
    return s
  }
}

enum PointerSettings {
  static var guidance: String { tr(.guidance) }
  static var customized: Bool {
    let value = CFPreferencesCopyAppValue(
      "cursorIsCustomized" as CFString, "com.apple.universalaccess" as CFString)
    return (value as? NSNumber)?.boolValue == true
  }
}
protocol CursorStore {
  var colorsCustomized: Bool { get }
  func get(_ key: String) -> Snapshot?
  func put(_ key: String, _ value: Snapshot) -> Bool
}
extension Registry: CursorStore {
  var colorsCustomized: Bool { PointerSettings.customized }
  func get(_ key: String) -> Snapshot? {
    if let value = capture(key) { return value }
    guard let id = Int32(key.split(separator: ".").last ?? ""), let original = fallback(id) else {
      return nil
    }
    return capture(key) ?? original
  }
  func put(_ key: String, _ value: Snapshot) -> Bool {
    var token: Int32 = 0
    return write(
      connection, key, true, true, value.size, value.point, value.count, value.delay,
      value.images as CFArray, &token) == 0
  }
}
extension CGImage {
  var pngData: Data? {
    let output = NSMutableData()
    guard
      let destination = CGImageDestinationCreateWithData(output, "public.png" as CFString, 1, nil)
    else { return nil }
    CGImageDestinationAddImage(destination, self, nil)
    guard CGImageDestinationFinalize(destination) else { return nil }
    return output as Data
  }
  var sufficientlyVisible: Bool {
    let bytes = pixels
    return stride(from: 3, to: bytes.count, by: 4).lazy.filter { bytes[$0] >= 30 }.prefix(8).count
      == 8
  }
  var pixels: Data {
    let ctx = CGContext(
      data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
      space: CGColorSpace(name: CGColorSpace.sRGB)!,
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.draw(self, in: CGRect(x: 0, y: 0, width: width, height: height))
    return Data(bytes: ctx.data!, count: height * width * 4)
  }
}
extension Snapshot {
  func matches(_ other: Snapshot?) -> Bool {
    guard let other, size == other.size, point == other.point, count == other.count,
      count == 1 || abs(delay - other.delay) < 0.0001
    else { return false }
    return images.allSatisfy { img in
      other.images.contains {
        img.width == $0.width && img.height == $0.height && img.pixels == $0.pixels
      }
    }
  }
}
struct Record: Codable {
  let key: String
  let size: CGSize
  let point: CGPoint
  let count: Int
  let delay: Double
  let files: [Data]
  init(_ name: String, _ s: Snapshot) throws {
    key = name
    size = s.size
    point = s.point
    count = s.count
    delay = s.delay
    files = try s.images.map {
      guard let png = $0.pngData else { throw Failure(tr(.saveImageFailed)) }
      return png
    }
  }
  func decode() throws -> Snapshot {
    guard Engine.keys.contains(key), (1...120).contains(count), (1...512).contains(size.width),
      (1...512).contains(size.height),
      point.x.isFinite, point.y.isFinite, delay.isFinite, (1...16).contains(files.count)
    else { throw Failure(tr(.badBackup)) }
    let images = try files.map { data -> CGImage in
      guard let src = CGImageSourceCreateWithData(data as CFData, nil),
        let properties = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [String: Any],
        let w = properties[kCGImagePropertyPixelWidth as String] as? Int,
        let h = properties[kCGImagePropertyPixelHeight as String] as? Int,
        (1...5120).contains(w), (1...65536).contains(h), w * h <= 16_000_000,
        let img = CGImageSourceCreateImageAtIndex(src, 0, nil)
      else { throw Failure(tr(.readImageFailed)) }
      return img
    }
    return Snapshot(size: size, point: point, count: count, delay: delay, images: images)
  }
}
extension Theme {
  func cursor(_ role: Role, _ scales: [Int] = [1, 2]) -> Snapshot {
    let n = side(role)
    return Snapshot(
      size: CGSize(width: n, height: n),
      point: hotspot(role),
      count: 1, delay: 0, images: scales.map { render(role, n * $0) })
  }
}
enum RegistrationFailure: LocalizedError {
  case rolledBack(String)
  case recoveryRequired(String, String)
  var errorDescription: String? {
    switch self {
    case .rolledBack(let reason): return tr(.rolledBack, reason)
    case .recoveryRequired(let reason, let detail): return tr(.rollbackFailed, reason, detail)
    }
  }
}
struct Engine {
  // Screenshots have paired system slots. Never register a hidden cursor.
  static let targets = Role.all.flatMap { role in
    [role.key].map { ($0, role) }
      + ([7, 9].contains(role.id) ? [("com.apple.cursor.\(role.id+1)", role)] : [])
  }
  static let keys = Set(targets.map { $0.0 })
  let store: CursorStore
  let backup: URL
  var active: Bool { FileManager.default.fileExists(atPath: backup.path) }
  func originals() throws -> [(String, Snapshot)] {
    let records = try PropertyListDecoder().decode(
      [Record].self, from: Theme.limited(backup, 128_000_000))
    guard Set(records.map(\.key)) == Self.keys, records.count == Self.keys.count else {
      throw Failure(tr(.incomplete))
    }
    return try records.map { ($0.key, try $0.decode()) }
  }
  func prepare() throws -> Data {
    var records = [Record]()
    for (key, role) in Self.targets {
      guard let s = store.get(key) else { throw Failure(tr(.backupFailed, role.name)) }
      let record = try Record(key, s)
      guard s.matches(try record.decode()) else { throw Failure(tr(.backupInvalid, role.name)) }
      records.append(record)
    }
    return try PropertyListEncoder().encode(records)
  }
  func restore() throws {
    let items = try originals()
    var failed = [String]()
    for (key, s) in items.reversed() {
      if s.matches(store.get(key)) { continue }
      if !store.put(key, s) { failed.append(key) }
    }
    for (key, s) in items where !s.matches(store.get(key)) { failed.append(key) }
    guard failed.isEmpty else {
      throw Failure(tr(.restoreFailed) + "\n" + Set(failed).sorted().joined(separator: ", "))
    }
    try FileManager.default.removeItem(at: backup)
  }
  // Registration can be lost after a successful write. Only compare with the last
  // explicitly applied theme, never assume the current draft was applied.
  func inspection(_ theme: Theme) -> (changed: [String], readError: Bool) {
    var changed = [String]()
    var readError = false
    var lastID: Int?
    var expected: Snapshot?
    for (key, role) in Self.targets {
      autoreleasepool {
        guard let found = store.get(key) else {
          readError = true
          changed.append(key)
          return
        }
        guard found.point == theme.hotspot(role), found.size.width == CGFloat(theme.side(role)),
          found.size.height == found.size.width, found.count == 1
        else {
          changed.append(key)
          return
        }
        if lastID != role.id {
          expected = theme.cursor(role, [1, 2, 5, 10])
          lastID = role.id
        }
        if expected?.matches(found) != true { changed.append(key) }
      }
    }
    return (changed, readError)
  }
  func mismatches(_ theme: Theme) -> [String] { inspection(theme).changed }
  func apply(_ theme: Theme) throws {
    guard !store.colorsCustomized else { throw Failure(PointerSettings.guidance) }
    var pending = [(String, Snapshot)]()
    var lastID: Int?
    for (key, role) in Self.targets {
      if role.id == lastID, let shared = pending.last?.1 {
        pending.append((key, shared))
        continue
      }
      let s = theme.cursor(role, [1, 2, 5, 10])
      guard s.images[0].sufficientlyVisible else {
        throw Failure(tr(.invisible, role.name))
      }
      pending.append((key, s))
      lastID = role.id
    }
    if !active {
      let data = try prepare()
      try FileManager.default.createDirectory(
        at: backup.deletingLastPathComponent(), withIntermediateDirectories: true)
      // Keep the first backup across reapplications. Publish only complete bytes.
      let staging = backup.deletingLastPathComponent().appendingPathComponent(
        UUID().uuidString + ".tmp")
      try data.write(to: staging, options: .withoutOverwriting)
      try FileManager.default.moveItem(at: staging, to: backup)
    }
    _ = try originals()
    guard !store.colorsCustomized else { throw Failure(PointerSettings.guidance) }
    do {
      for (name, s) in pending where !store.put(name, s) { throw Failure(tr(.writeDenied, name)) }
      for (name, s) in pending where !s.matches(store.get(name)) {
        throw Failure(tr(.readMismatch, name))
      }
    } catch {
      let message = readableError(error)
      do { try restore() } catch {
        throw RegistrationFailure.recoveryRequired(message, readableError(error))
      }
      throw RegistrationFailure.rolledBack(message)
    }
  }
}

// System-provided error descriptions can be in a different language. Render
// common failures ourselves and retain a diagnostic code for unknown ones.
func readableError(_ error: Error) -> String {
  if let custom = error as? Failure { return custom.localizedDescription }
  if let registration = error as? RegistrationFailure { return registration.localizedDescription }
  if error is DecodingError { return tr(.invalidDocument) }
  if let cocoa = error as? CocoaError {
    switch cocoa.code {
    case .fileReadNoPermission, .fileWriteNoPermission, .fileWriteVolumeReadOnly:
      return tr(.accessDenied)
    case .fileNoSuchFile, .fileReadNoSuchFile: return tr(.fileMissing)
    case .fileReadCorruptFile, .fileReadInapplicableStringEncoding: return tr(.invalidDocument)
    case .fileWriteOutOfSpace: return tr(.outOfSpace)
    case .fileWriteFileExists: return tr(.fileExists)
    default: break
    }
  }
  let other = error as NSError
  return tr(.fileError, other.domain, other.code)
}
