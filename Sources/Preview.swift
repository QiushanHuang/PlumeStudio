import SwiftUI

// A preview is keyed by the pixels it actually displays. Hotspots and logical
// point sizes do not affect the raster of an enlarged glyph.
struct PreviewArt: Hashable {
  let role: Role
  var palette: Palette
  let stamp: Stamp?

  init(_ theme: Theme, _ role: Role) {
    self.role = role
    stamp = theme.stamps[role.id]
    let original = theme.style(role)
    var style = stamp == nil ? original : Palette()
    if !role.hasArrow { style.shape = 0 }
    if !style.accentEnabled { style.accent = 0 }
    style.size = 32
    style.opacity = original.opacity
    palette = style
  }
  func render(_ side: Int) -> CGImage {
    var theme = Theme(base: palette)
    theme.stamps[role.id] = stamp
    return theme.render(role, side)
  }
}

private final class Lookup<T: Hashable>: NSObject {
  let value: T
  init(_ value: T) { self.value = value }
  override var hash: Int { value.hashValue }
  override func isEqual(_ object: Any?) -> Bool { (object as? Lookup)?.value == value }
}

struct PointerKey: Hashable {
  let art: PreviewArt
  let size: Int
  let x: Int
  let y: Int
  init(_ theme: Theme, _ role: Role) {
    art = PreviewArt(theme, role)
    size = theme.side(role)
    let p = theme.hotspot(role)
    x = Int(p.x)
    y = Int(p.y)
  }
}
private struct RasterKey: Hashable {
  let art: PreviewArt
  let side: Int
}

@MainActor
enum PreviewCache {
  private static let images: NSCache<Lookup<RasterKey>, CGImage> = {
    let cache = NSCache<Lookup<RasterKey>, CGImage>()
    cache.totalCostLimit = 16 * 1024 * 1024
    cache.countLimit = 256
    return cache
  }()
  private static let cursors: NSCache<Lookup<PointerKey>, NSCursor> = {
    let cache = NSCache<Lookup<PointerKey>, NSCursor>()
    cache.countLimit = 48
    cache.totalCostLimit = 6 * 1024 * 1024
    return cache
  }()
  static func image(_ art: PreviewArt, _ side: Int) -> CGImage {
    let key = Lookup(RasterKey(art: art, side: side))
    if let hit = images.object(forKey: key) { return hit }
    let img = art.render(side)
    images.setObject(
      img, forKey: key, cost: img.bytesPerRow * img.height + (art.stamp?.png.count ?? 0))
    return img
  }
  static func cursor(_ key: PointerKey) -> NSCursor {
    let lookup = Lookup(key)
    if let hit = cursors.object(forKey: lookup) { return hit }
    let item = build(key)
    cursors.setObject(
      item, forKey: lookup, cost: 20 * key.size * key.size + (key.art.stamp?.png.count ?? 0))
    return item
  }
  private static func build(_ key: PointerKey) -> NSCursor {
    let img = NSImage(size: NSSize(width: key.size, height: key.size))
    for scale in [1, 2] {
      let rep = NSBitmapImageRep(cgImage: image(key.art, key.size * scale))
      rep.size = img.size
      img.addRepresentation(rep)
    }
    return NSCursor(image: img, hotSpot: NSPoint(x: key.x, y: key.y))
  }
}

struct Glyph: View, Equatable {
  private let art: PreviewArt
  private let size: Double
  private let shadow: Bool
  private let opacity: Double
  init(t: Theme, r: Role, size: Double, shadow: Bool = false) {
    var a = PreviewArt(t, r)
    self.opacity = a.palette.opacity
    // Apply opacity to the composited image without re-rasterising its paths.
    a.palette.opacity = 1
    self.art = a
    self.size = size
    self.shadow = shadow
  }
  var body: some View {
    let side = max(2, min(1536, Int((size * 2).rounded())))
    Image(decorative: PreviewCache.image(art, side), scale: 2)
      .resizable().interpolation(art.stamp != nil ? .none : .high)
      .frame(width: size, height: size)
      .shadow(
        color: shadow ? .black.opacity(0.18) : .clear, radius: shadow ? size * 0.038 : 0,
        y: shadow ? size * 0.035 : 0
      )
      .opacity(opacity).accessibilityHidden(true)
  }
}

struct HoverZone: NSViewRepresentable {
  let normalKey: PointerKey
  let pressedKey: PointerKey?
  let deferred: Bool
  var choose: (() -> Void)?
  init(
    theme: Theme, role: Role, pressed: Role? = nil, deferred: Bool = false,
    choose: (() -> Void)? = nil
  ) {
    self.deferred = deferred
    normalKey = PointerKey(theme, role)
    pressedKey = pressed.map { PointerKey(theme, $0) }
    self.choose = choose
  }
  final class Zone: NSView {
    var normal: NSCursor = .arrow
    var pressed: NSCursor?
    var choose: (() -> Void)?
    var normalKey: PointerKey?
    var pressedKey: PointerKey?
    private var isTracking = false
    private var origin = CGPoint.zero
    private var dragged = false
    override func resetCursorRects() {
      addCursorRect(bounds, cursor: isTracking ? pressed ?? normal : normal)
    }
    override func mouseDown(with event: NSEvent) {
      origin = event.locationInWindow
      isTracking = true
      dragged = false
      pressed?.set()
    }
    override func mouseDragged(with event: NSEvent) {
      if abs(origin.x - event.locationInWindow.x) + abs(origin.y - event.locationInWindow.y) > 4 {
        dragged = true
      }
      if pressed != nil && NSCursor.current !== pressed { pressed?.set() }
    }
    override func mouseUp(with event: NSEvent) {
      isTracking = false
      window?.invalidateCursorRects(for: self)
      if bounds.contains(convert(event.locationInWindow, from: nil)) {
        normal.set()
        if !dragged { choose?() }
      }
    }
    func configure(_ normal: PointerKey, _ pressed: PointerKey?) {
      guard normalKey != normal || pressedKey != pressed else { return }
      normalKey = normal
      pressedKey = pressed
      self.normal = PreviewCache.cursor(normal)
      self.pressed = pressed.map { PreviewCache.cursor($0) }
      window?.invalidateCursorRects(for: self)
    }
  }
  func makeNSView(context: Context) -> Zone { Zone() }
  func updateNSView(_ view: Zone, context: Context) {
    view.choose = choose
    // A slider owns the mouse until release. Keep drawing the live preview,
    // but only rebuild the native cursor once it can actually be hovered.
    if !deferred || view.normalKey == nil { view.configure(normalKey, pressedKey) }
  }
}
