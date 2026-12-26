import AppKit
import ImageIO

struct Role: Identifiable, Hashable {
  var hasArrow: Bool { [0, 2, 3, 4, 5, 24, 25, 40].contains(id) }
  static let indexed = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
  static func find(_ id: Int) -> Role { indexed[id] ?? all[0] }
  static func filtered(_ query: String, onlyEdited: Bool, edits: Set<Int>) -> [(String, [Role])] {
    let keyword = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    return groups.compactMap { name, roles in
      func matches(_ key: Phrase) -> Bool {
        AppLanguage.allCases.contains {
          LocalText.string(key, in: $0).lowercased().contains(keyword)
        }
      }
      let groupMatch = keyword.isEmpty || matches(name)
      let found = roles.filter { r in
        (!onlyEdited || edits.contains(r.id))
          && (groupMatch || matches(r.title) || aliases[r.id]?.contains(keyword) == true)
      }
      return found.isEmpty ? nil : (tr(name), found)
    }
  }
  private static let aliases = [
    0: "pointer arrow 默认 选择 鼠标", 1: "text ibeam 文字 编辑", 13: "link hand 手指 网页",
    3: "not allowed 禁用", 5: "copy 拷贝", 11: "closed hand 拖动", 12: "open hand 手掌",
    7: "screenshot 截图", 9: "screenshot 截图", 20: "crosshair 准心", 26: "竖向文字",
    19: "resize 水平", 23: "resize 垂直", 42: "zoom 缩放", 43: "zoom 缩放", 44: "wait 忙碌",
  ]
  let id: Int
  let title: Phrase
  var name: String { tr(title) }
  var key: String {
    if id == 0 || id == 1 || id == 44 {
      return "com.apple.coregraphics." + [0: "ArrowS", 1: "IBeamS", 44: "Wait"][id]!
    }
    return "com.apple.cursor.\(id)"
  }
  var hotspot: CGPoint {
    switch id {
    case 0, 2, 3, 4, 5, 24, 25, 40: return CGPoint(x: 5, y: 3)
    case 13: return CGPoint(x: 13, y: 4)
    case 42, 43: return CGPoint(x: 13, y: 13)
    default: return CGPoint(x: 16, y: 16)
    }
  }
  static let groups: [(Phrase, [Role])] = [
    (
      .common,
      [
        Role(id: 0, title: .arrow),
        Role(id: 13, title: .link),
        Role(id: 1, title: .text),
        Role(id: 26, title: .verticalText),
        Role(id: 20, title: .crosshair),
        Role(id: 41, title: .cell),
        Role(id: 40, title: .help),
      ]
    ),
    (
      .dragDrop,
      [
        Role(id: 12, title: .openHand),
        Role(id: 11, title: .closedHand),
        Role(id: 39, title: .move),
        Role(id: 5, title: .copy),
        Role(id: 2, title: .alias),
        Role(id: 3, title: .forbidden),
        Role(id: 24, title: .context),
        Role(id: 25, title: .remove),
      ]
    ),
    (
      .tools,
      [
        Role(id: 42, title: .zoomIn),
        Role(id: 43, title: .zoomOut),
        Role(id: 7, title: .captureArea),
        Role(id: 9, title: .captureWindow),
        Role(id: 4, title: .busy),
        Role(id: 44, title: .wait),
      ]
    ),
    (
      .counting,
      [
        Role(id: 14, title: .countUp),
        Role(id: 15, title: .countDown),
        Role(id: 16, title: .countBoth),
      ]
    ),
    (
      .rows,
      [
        Role(id: 19, title: .column),
        Role(id: 23, title: .row),
        Role(id: 17, title: .columnLeft),
        Role(id: 18, title: .columnRight),
        Role(id: 21, title: .rowUp),
        Role(id: 22, title: .rowDown),
      ]
    ),
    (
      .edges,
      [
        Role(id: 27, title: .east),
        Role(id: 28, title: .horizontal),
        Role(id: 29, title: .northEast),
        Role(id: 30, title: .diagonalUp),
        Role(id: 31, title: .north),
        Role(id: 32, title: .vertical),
        Role(id: 33, title: .northWest),
        Role(id: 34, title: .diagonalDown),
        Role(id: 35, title: .southEast),
        Role(id: 36, title: .south),
        Role(id: 37, title: .southWest),
        Role(id: 38, title: .west),
      ]
    ),
  ]
  static let all = groups.flatMap { $0.1 }
}
struct Palette: Codable, Hashable {
  var ink = 0x6456ED
  var edge = 0xFFFFFF
  var accent = 0x80F4D4
  // Missing in 1.0 themes. Use nil for the original enabled state.
  var hideAccent: Bool?
  var accentEnabled: Bool {
    get { hideAccent != true }
    set { hideAccent = newValue ? nil : true }
  }
  var swatches: [Int] { accentEnabled ? [ink, edge, accent] : [ink, edge] }
  var symbolColor: Int {
    if accentEnabled && accent != ink { return accent }
    func luminance(_ rgb: Int) -> Double {
      func channel(_ shift: Int) -> Double {
        let n = Double(rgb >> shift & 255) / 255
        return n <= 0.04045 ? n / 12.92 : pow((n + 0.055) / 1.055, 2.4)
      }
      return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0)
    }
    let a = luminance(ink)
    let b = luminance(edge)
    if (max(a, b) + 0.05) / (min(a, b) + 0.05) >= 3 { return edge }
    return a > 0.179 ? 0 : 0xffffff
  }
  var opacity = 1.0
  var size = 32.0
  var weight = 1.6
  var shape = 0
  static let sets = [
    Palette(), Palette(ink: 0x202636, accent: 0xFFCD50, shape: 1),
    Palette(ink: 0xF95656, edge: 0x471830, accent: 0xFFF2B5, shape: 2),
    Palette(ink: 0x00A998, edge: 0x0E3840, accent: 0xCBFF70),
    Palette(ink: 0xFFFFFF, edge: 0x161925, accent: 0x59B8FF, shape: 1),
  ]
  var valid: Bool {
    [ink, edge, accent].allSatisfy { (0...0xffffff).contains($0) } && (0.2...1).contains(opacity)
      && (20...64).contains(size) && (0.5...3).contains(weight) && (0...2).contains(shape)
  }
}
extension NSColor {
  convenience init(rgb: Int) {
    self.init(
      srgbRed: Double(rgb >> 16 & 255) / 255, green: Double(rgb >> 8 & 255) / 255,
      blue: Double(rgb & 255) / 255, alpha: 1)
  }
  var rgb: Int {
    let c = usingColorSpace(.sRGB) ?? .black
    func byte(_ x: CGFloat) -> Int { max(0, min(255, Int((255 * x).rounded()))) }
    return byte(c.redComponent) * 65536 + byte(c.greenComponent) * 256 + byte(c.blueComponent)
  }
}
struct Stamp: Codable, Hashable {
  let png: Data
  private static let decoded: NSCache<NSData, CGImage> = {
    let cache = NSCache<NSData, CGImage>()
    cache.totalCostLimit = 32 * 1024 * 1024
    cache.countLimit = 48
    return cache
  }()

  var bitmap: CGImage? {
    let key = png as NSData
    if let cached = Self.decoded.object(forKey: key) { return cached }
    guard let image = decode() else { return nil }
    Self.decoded.setObject(image, forKey: key, cost: png.count + image.height * image.bytesPerRow)
    return image
  }

  private func decode() -> CGImage? {
    guard png.count <= 2_000_000, png.starts(with: [137, 80, 78, 71, 13, 10, 26, 10]),
      let src = CGImageSourceCreateWithData(png as CFData, nil),
      let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [String: Any],
      let w = props[kCGImagePropertyPixelWidth as String] as? Int,
      let h = props[kCGImagePropertyPixelHeight as String] as? Int,
      (1...2048).contains(w), (1...2048).contains(h)
    else { return nil }
    return CGImageSourceCreateImageAtIndex(
      src, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary)
  }
}
struct Theme: Codable, Equatable {
  static let maximumBytes = 120_000_000
  var base = Palette()
  var local = [Int: Palette]()
  var stamps = [Int: Stamp]()
  var points = [Int: CGPoint]()
  var customIDs: Set<Int> { Set(local.keys).union(stamps.keys).union(points.keys) }
  func side(_ role: Role) -> Int { Int(style(role).size.rounded()) }
  func hotspot(_ role: Role) -> CGPoint {
    let n = Double(side(role))
    let p = point(role)
    return CGPoint(x: floor(p.x * n / 32), y: floor(p.y * n / 32))
  }
  mutating func setHotspot(_ role: Role, x: Int, y: Int) {
    let n = side(role)
    func logical(_ v: Int) -> Double {
      // Store a logical coordinate even for odd cursor sizes.
      let coordinate = Double(min(n - 1, max(0, v))) * 32 / Double(n)
      return coordinate == 0 ? 0 : coordinate.nextUp
    }
    points[role.id] = CGPoint(x: logical(x), y: logical(y))
  }
  func style(_ role: Role) -> Palette { local[role.id] ?? base }
  func point(_ role: Role) -> CGPoint {
    if let pt = points[role.id] { return pt }
    if stamps[role.id] != nil { return CGPoint(x: 16, y: 16) }
    return role.hotspot
  }
  static func load(_ url: URL) throws -> Theme {
    let t = try JSONDecoder().decode(Self.self, from: limited(url, maximumBytes))
    let keys = Set(Role.all.map(\.id))
    guard t.base.valid, t.local.allSatisfy({ keys.contains($0.key) && $0.value.valid }),
      t.points.allSatisfy({
        keys.contains($0.key) && (0..<32).contains($0.value.x) && (0..<32).contains($0.value.y)
      }),
      t.stamps.allSatisfy({ keys.contains($0.key) && $0.value.bitmap != nil })
    else { throw Failure(tr(.themeOutOfRange)) }
    return t
  }
  static func limited(_ url: URL, _ max: Int) throws -> Data {
    let file = try FileHandle(forReadingFrom: url)
    defer { try? file.close() }
    guard let d = try file.read(upToCount: max + 1), d.count <= max else {
      throw Failure(tr(.emptyFile))
    }
    return d
  }
}
struct Failure: LocalizedError {
  let errorDescription: String?
  init(_ text: String) { errorDescription = text }
}
func canvas(_ side: Int) -> CGContext {
  CGContext(
    data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
    space: CGColorSpace(name: CGColorSpace.sRGB)!,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
}
extension Theme {
  func render(_ role: Role, _ side: Int) -> CGImage {
    let c = canvas(side)
    let p = style(role)
    let unit = Double(side) / 32
    c.setAlpha(p.opacity)
    c.beginTransparencyLayer(auxiliaryInfo: nil)
    c.scaleBy(x: unit, y: unit)
    if let img = stamps[role.id]?.bitmap {
      drawStamp(img, in: c)
    } else {
      c.translateBy(x: 0, y: 32)
      c.scaleBy(x: 1, y: -1)
      drawRole(role.id, p, c)
    }
    c.endTransparencyLayer()
    return c.makeImage()!
  }
}
private func drawStamp(_ img: CGImage, in c: CGContext) {
  let factor = 32.0 / Double(max(img.width, img.height))
  let w = Double(img.width) * factor
  let h = Double(img.height) * factor
  c.interpolationQuality = img.width == 32 && img.height == 32 ? .none : .high
  c.draw(img, in: CGRect(x: (32 - w) / 2, y: (32 - h) / 2, width: w, height: h))
}

func sampleStamp(_ img: CGImage, side: Int, opacity: Double) -> CGImage {
  let c = canvas(side)
  c.scaleBy(x: Double(side) / 32, y: Double(side) / 32)
  c.setAlpha(opacity)
  drawStamp(img, in: c)
  return c.makeImage()!
}
private func drawRole(_ id: Int, _ p: Palette, _ c: CGContext) {
  func color(_ code: Int) -> CGColor {
    CGColor(
      colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
      components: [
        CGFloat(code >> 16 & 255) / 255, CGFloat(code >> 8 & 255) / 255, CGFloat(code & 255) / 255,
        1,
      ])!
  }
  let ink = color(p.ink)
  let edge = color(p.edge)
  let pop = color(p.symbolColor)
  let detail = color(p.accent)
  c.setLineJoin(.round)
  c.setLineCap(.round)
  func line(_ coords: [Double], _ width: Double, _ color: CGColor, _ closed: Bool = false) {
    c.beginPath()
    for i in stride(from: 0, to: coords.count, by: 2) {
      let v = CGPoint(x: coords[i], y: coords[i + 1])
      if i == 0 { c.move(to: v) } else { c.addLine(to: v) }
    }
    if closed { c.closePath() }
    c.setStrokeColor(color)
    c.setLineWidth(width)
    c.strokePath()
  }
  func strokes(_ paths: [[Double]], _ width: Double = 3) {
    for (w, col) in [(width + 2 * p.weight, edge), (width, ink)] {
      for path in paths { line(path, w, col) }
    }
  }
  func fill(_ path: CGPath, _ color: CGColor) {
    c.addPath(path)
    c.setStrokeColor(edge)
    c.setLineWidth(2 * p.weight)
    c.strokePath()
    c.addPath(path)
    c.setFillColor(color)
    c.fillPath()
  }
  func circle(_ x: Double, _ y: Double, _ r: Double, _ color: CGColor, _ border: Bool = false) {
    let rect = CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)
    if border {
      fill(CGPath(ellipseIn: rect, transform: nil), color)
    } else {
      c.setFillColor(color)
      c.fillEllipse(in: rect)
    }
  }
  func rotate(_ degrees: Double) {
    c.translateBy(x: 16, y: 16)
    c.rotate(by: degrees * .pi / 180)
    c.translateBy(x: -16, y: -16)
  }
  func arrow() {
    let a = CGMutablePath()
    a.move(to: CGPoint(x: 5, y: 3))
    let vertices: [[Double]] = [
      [25, 18, 16.6, 19, 21, 27, 16.4, 29, 12, 20.8, 5, 27], [26, 17, 17, 19, 13, 28],
      [25, 22, 14, 19, 7, 28],
    ]
    let v = vertices[p.shape]
    for n in stride(from: 0, to: v.count, by: 2) { a.addLine(to: CGPoint(x: v[n], y: v[n + 1])) }
    a.closeSubpath()
    fill(a, ink)
    if p.accentEnabled { line([8.6, 11, 8.6, p.shape == 1 ? 12 : 18], 2, detail) }
  }
  switch id {
  case 0: arrow()
  case 1, 26:
    if id == 26 { rotate(90) }
    strokes([
      [16, 7, 16, 25], [10, 5, 13, 5, 16, 7, 19, 5, 22, 5],
      [10, 27, 13, 27, 16, 25, 19, 27, 22, 27],
    ])
    if p.accentEnabled { line([16, 13, 16, 19], 1.7, detail) }
  case 11, 12, 13, 14, 15, 16:
    let hand = CGMutablePath()
    hand.move(to: CGPoint(x: 12, y: 28))
    hand.addLine(to: CGPoint(x: 4, y: 17))
    hand.addQuadCurve(to: CGPoint(x: 8, y: 14), control: CGPoint(x: 2, y: 11))
    hand.addLine(to: CGPoint(x: 11, y: 17))
    for (i, top) in (id == 13 ? [4, 12, 13, 15] : id >= 12 ? [7, 4, 6, 10] : [12, 10, 11, 13])
      .enumerated()
    {
      let x = Double(11 + i * 4)
      let y = Double(top)
      hand.addLine(to: CGPoint(x: x, y: y + 2))
      hand.addCurve(
        to: CGPoint(x: x + 4, y: y + 2), control1: CGPoint(x: x, y: y - 1),
        control2: CGPoint(x: x + 4, y: y - 1))
      hand.addLine(to: CGPoint(x: x + 4, y: 17))
    }
    hand.addQuadCurve(to: CGPoint(x: 24, y: 28), control: CGPoint(x: 27, y: 24))
    hand.closeSubpath()
    fill(hand, ink)
    if p.accentEnabled { for x: Double in [15, 19, 23] { line([x, 14, x, 17], 1.2, detail) } }
    if id >= 14 {
      circle(20, 22, 7, pop, true)
      line([20, 18, 20, 26], 1.8, ink)
      if id != 15 { line([17, 21, 20, 18, 23, 21], 1.8, ink) }
      if id != 14 { line([17, 23, 20, 26, 23, 23], 1.8, ink) }
    } else {
      if p.accentEnabled { line([15, 25, 22, 25], 2, detail) }
    }
  case 20, 41, 7, 39:
    if id == 41 {
      strokes([[16, 6, 16, 26], [6, 16, 26, 16]], 6)
    } else {
      var parts: [[Double]] = [
        [5, 16, 12, 16], [20, 16, 27, 16], [16, 5, 16, 12], [16, 20, 16, 27],
      ]
      if id == 39 {
        parts += [
          [9, 12, 5, 16, 9, 20], [23, 12, 27, 16, 23, 20], [12, 9, 16, 5, 20, 9],
          [12, 23, 16, 27, 20, 23],
        ]
      }
      strokes(parts, 2.4)
      if id == 7 { line([20, 20, 27, 20, 27, 27, 20, 27], 2, ink, true) }
    }
    if p.accentEnabled { circle(16, 16, 2, detail) }
  case 9:
    fill(
      CGPath(
        roundedRect: CGRect(x: 4, y: 9, width: 24, height: 16), cornerWidth: 3, cornerHeight: 3,
        transform: nil), ink)
    line([12, 8, 20, 8], 4, ink)
    circle(16, 17, 6, pop)
    circle(16, 17, 3.5, ink)
  case 42, 43:
    strokes([[20, 20, 26, 26]], 4)
    circle(13, 13, 9, ink, true)
    line([8, 13, 18, 13], 2.4, pop)
    if id == 42 { line([13, 8, 13, 18], 2.4, pop) }
  case 44:
    circle(16, 16, 11, ink, true)
    c.setStrokeColor(pop)
    c.setLineWidth(2.5)
    c.addArc(
      center: CGPoint(x: 16, y: 16), radius: 7, startAngle: 0, endAngle: 4.5, clockwise: false)
    c.strokePath()
    if p.accentEnabled { circle(16, 16, 2, detail) }
  case 2, 3, 4, 5, 24, 25, 40:
    c.saveGState()
    c.translateBy(x: 1.25, y: 0.75)
    c.scaleBy(x: 0.75, y: 0.75)
    arrow()
    c.restoreGState()
    circle(22, 22, 7, pop, true)
    switch id {
    case 2:
      line([18, 25, 18, 21, 25, 21], 2, ink)
      line([22, 18, 25, 21, 22, 24], 2, ink)
    case 3: line([18, 18, 26, 26], 2.6, ink)
    case 4: line([22, 18, 22, 22, 25, 23], 2, ink)
    case 5:
      line([18, 22, 26, 22], 2, ink)
      line([22, 18, 22, 26], 2, ink)
    case 24: for y: Double in [19, 22, 25] { line([19, y, 25, y], 1.6, ink) }
    case 25:
      line([19, 19, 25, 25], 2, ink)
      line([25, 19, 19, 25], 2, ink)
    default:
      line([20, 20, 21, 18.5, 24, 18.5, 25, 21, 22, 23], 2, ink)
      circle(22, 26, 1.2, ink)
    }
  default:
    let angles: [Int: Double] = [
      17: 180, 21: -90, 22: 90, 23: 90, 29: -45, 30: -45, 31: -90, 32: 90, 33: -135, 34: 45, 35: 45,
      36: 90, 37: 135, 38: 180,
    ]
    rotate(angles[id] ?? 0)
    let both = [19, 23, 28, 30, 32, 34].contains(id)
    var paths: [[Double]] = [[6, 16, 26, 16], [20, 10, 26, 16, 20, 22]]
    if both { paths.append([12, 10, 6, 16, 12, 22]) }
    if id < 24 { paths.append(both ? [16, 7, 16, 25] : [6, 9, 6, 23]) }
    strokes(paths, 2.8)
    if p.accentEnabled { circle(16, 16, 1.6, detail) }
  }
}
