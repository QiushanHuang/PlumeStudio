import SwiftUI

// RGBA, premultiplied, top row first. Never edit the document until Done.
struct GridImage: Equatable {
  var data: Data
  init(_ theme: Theme, _ role: Role) {
    var copy = theme
    var style = theme.style(role)
    style.opacity = 1
    copy.local[role.id] = style
    data = copy.render(role, 32).pixels
  }
  var visible: Bool { stride(from: 3, to: data.count, by: 4).contains { data[$0] >= 30 } }
  mutating func stroke(_ a: CGPoint, _ b: CGPoint, _ rgb: Int?, width: Int) {
    let dx = b.x - a.x
    let dy = b.y - a.y
    let count = max(1, Int(max(abs(dx), abs(dy)).rounded(.up)))
    let value = rgb ?? 0
    let bytes: [UInt8] = [
      UInt8(value >> 16), UInt8((value >> 8) & 255), UInt8(value & 255), rgb == nil ? 0 : 255,
    ]
    data.withUnsafeMutableBytes { (buffer: UnsafeMutableRawBufferPointer) in
      for i in 0...count {
        let u = Double(i) / Double(count)
        let x = Int(floor(a.x + dx * u)) - width / 2
        let y = Int(floor(a.y + dy * u)) - width / 2
        for py in y..<(y + width) where (0..<32).contains(py) {
          for px in x..<(x + width) where (0..<32).contains(px) {
            let offset = (py * 32 + px) * 4
            for byte in 0...3 { buffer[offset + byte] = bytes[byte] }
          }
        }
      }
    }
  }
  var cg: CGImage {
    let ctx = canvas(32)
    data.copyBytes(to: ctx.data!.assumingMemoryBound(to: UInt8.self), count: data.count)
    return ctx.makeImage()!
  }
}
struct PaintSession {
  private(set) var drawing: GridImage
  private var history = [GridImage]()
  private var future = [GridImage]()
  private var last: CGPoint?
  private var inStroke = false
  var canUndo: Bool { !history.isEmpty }
  var canRedo: Bool { !future.isEmpty }
  init(_ drawing: GridImage) { self.drawing = drawing }
  private mutating func commit(_ next: GridImage, save: Bool = true) {
    guard next != drawing else { return }
    if save {
      history.append(drawing)
      if history.count > 80 { history.removeFirst() }
      future.removeAll(keepingCapacity: true)
    }
    drawing = next
  }
  mutating func clear() {
    finish()
    var blank = drawing
    blank.data = Data(count: 4096)
    commit(blank)
  }
  mutating func step(_ forward: Bool) {
    finish()
    if forward, let next = future.popLast() {
      history.append(drawing)
      drawing = next
    }
    if !forward, let prior = history.popLast() {
      future.append(drawing)
      drawing = prior
    }
  }
  mutating func paint(_ p: CGPoint, color: Int?, width: Int) {
    let cell = CGPoint(x: floor(p.x), y: floor(p.y))
    if cell == last { return }
    var next = drawing
    next.stroke(last ?? cell, cell, color, width: width)
    last = cell
    guard drawing != next else { return }
    commit(next, save: !inStroke)
    inStroke = true
  }
  mutating func finish() {
    last = nil
    inStroke = false
  }
}

// Draw both low-resolution layers with explicit nearest-neighbor sampling.
// NSHostingView's snapshot renderer may smooth a resized Image on Retina.
private struct PixelLayers: NSViewRepresentable {
  let checker: CGImage
  let bitmap: CGImage
  final class Surface: NSView {
    var base: CGImage?
    var bitmap: CGImage?
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
    override func draw(_ dirtyRect: NSRect) {
      guard let base, let bitmap, let ctx = NSGraphicsContext.current?.cgContext else { return }
      ctx.saveGState()
      ctx.interpolationQuality = .none
      ctx.draw(base, in: bounds)
      ctx.draw(bitmap, in: bounds)
      ctx.restoreGState()
    }
  }
  func makeNSView(context: Context) -> Surface { Surface() }
  func updateNSView(_ surface: Surface, context: Context) {
    if bitmap !== surface.bitmap {
      surface.base = checker
      surface.bitmap = bitmap
      surface.needsDisplay = true
    }
  }
}

private struct DrawingPad: View {
  let bitmap: CGImage
  let color: Int?
  let brush: Int
  let stroke: (CGPoint) -> Void
  let finish: () -> Void
  @State private var hovered: CGPoint?
  private static let checker: CGImage = {
    let c = canvas(32)
    c.setFillColor(gray: 0.98, alpha: 1)
    c.fill(CGRect(x: 0, y: 0, width: 32, height: 32))
    c.setFillColor(gray: 0.865, alpha: 1)
    for i in 0..<1024 where (i / 32 + i % 32) % 2 == 0 {
      c.fill(CGRect(x: i % 32, y: i / 32, width: 1, height: 1))
    }
    return c.makeImage()!
  }()
  private static let grid: Path = {
    var p = Path()
    for i in 0...32 {
      p.move(to: CGPoint(x: i * 12, y: 0))
      p.addLine(to: CGPoint(x: i * 12, y: 384))
      p.move(to: CGPoint(x: 0, y: i * 12))
      p.addLine(to: CGPoint(x: 384, y: i * 12))
    }
    return p
  }()
  private func cell(_ p: CGPoint) -> CGPoint { CGPoint(x: floor(p.x / 12), y: floor(p.y / 12)) }
  var body: some View {
    ZStack(alignment: .topLeading) {
      PixelLayers(checker: Self.checker, bitmap: bitmap).allowsHitTesting(false)
      Self.grid.stroke(.black.opacity(0.12), lineWidth: 0.5)
      if let p = hovered {
        Rectangle().fill(
          color.map { Color(nsColor: NSColor(rgb: $0)).opacity(0.7) } ?? .white.opacity(0.7)
        )
        .overlay(Rectangle().stroke(.black, lineWidth: 1))
        .frame(width: CGFloat(brush) * 12, height: CGFloat(brush) * 12)
        .offset(x: (p.x - Double(brush / 2)) * 12, y: (p.y - Double(brush / 2)) * 12)
        .allowsHitTesting(false)
      }
    }.frame(width: 384, height: 384).clipped().contentShape(Rectangle())
      .onContinuousHover { phase in
        switch phase {
        case .active(let location):
          let next = cell(location)
          if hovered != next { hovered = next }
        case .ended: hovered = nil
        }
      }
      .gesture(
        DragGesture(minimumDistance: 0).onChanged { event in
          stroke(cell(event.location))
        }.onEnded { _ in finish() }
      )
      .accessibilityElement().accessibilityLabel(tr(.canvasLabel))
  }
}

struct PixelEditor: View {
  let doc: Document
  let role: Role
  @Environment(\.dismiss) var dismiss
  @State private var session: PaintSession
  @State private var color: Color
  @State private var erase = false
  @State private var width = 1
  @State private var error = false
  @State private var discard = false
  private let initial: GridImage
  private let palette: Palette
  init(_ doc: Document, _ role: Role) {
    self.doc = doc
    self.role = role
    initial = GridImage(doc.theme, role)
    palette = doc.theme.style(role)
    _session = State(initialValue: PaintSession(initial))
    _color = State(initialValue: Color(nsColor: NSColor(rgb: palette.ink)))
  }
  private var changed: Bool { session.drawing != initial }
  private func save(_ image: CGImage) {
    guard let data = image.pngData else {
      error = true
      return
    }
    var edit = doc.theme
    edit.points[role.id] = edit.point(role)
    edit.stamps[role.id] = Stamp(png: data)
    doc.theme = edit
    dismiss()
  }
  var body: some View {
    let bitmap = session.drawing.cg
    let n = Int(palette.size.rounded())
    let sample = sampleStamp(bitmap, side: n, opacity: palette.opacity)
    let ready = sample.sufficientlyVisible
    let visible = session.drawing.visible
    let ink = erase ? nil : NSColor(color).rgb
    VStack(alignment: .leading, spacing: 17) {
      HStack(spacing: 12) {
        Text(tr(.drawTitle, role.name)).font(.title2.bold())
        Text("32 × 32").font(.callout.monospacedDigit()).foregroundStyle(.secondary)
        Spacer()
        IconButton(tr(.undo), "arrow.uturn.backward") { session.step(false) }.keyboardShortcut("z")
          .disabled(!session.canUndo)
        IconButton(tr(.redo), "arrow.uturn.forward") { session.step(true) }.keyboardShortcut(
          "z", modifiers: [.command, .shift]
        ).disabled(!session.canRedo)
        Button(tr(.clearCanvas)) { session.clear() }.disabled(!visible)
      }
      HStack(spacing: 20) {
        DrawingPad(
          bitmap: bitmap, color: ink, brush: width,
          stroke: { session.paint($0, color: ink, width: width) }, finish: { session.finish() })
        VStack(alignment: .leading, spacing: 15) {
          Picker(tr(.paintTools), selection: $erase) {
            Label(tr(.pen), systemImage: "pencil").tag(false)
            Label(tr(.eraser), systemImage: "eraser").tag(true)
          }.labelsHidden().pickerStyle(.segmented)
          Picker(tr(.brushWidth), selection: $width) {
            ForEach(1...4, id: \.self) { Text("\($0)").tag($0) }
          }.pickerStyle(.segmented).help(tr(.brushHelp))
          Divider()
          ColorPicker(tr(.penColor), selection: $color, supportsOpacity: false).onChange(of: color)
          { _, _ in
            erase = false
          }
          HStack {
            ForEach(palette.swatches.indices, id: \.self) { idx in
              let rgb = palette.swatches[idx]
              let swatch = Color(nsColor: NSColor(rgb: rgb))
              Button {
                color = swatch
                erase = false
              } label: {
                Circle().fill(swatch).overlay(Circle().stroke(.gray.opacity(0.45))).frame(
                  width: 25, height: 25
                )
                .padding(3).overlay(
                  Circle().stroke(ink == rgb ? Color.plume : .clear, lineWidth: 1.5))
              }.buttonStyle(.plain).accessibilityLabel([tr(.fill), tr(.outline), tr(.accent)][idx])
            }
          }
          Spacer()
          HStack {
            Text(tr(.actualSize)).font(.headline)
            Spacer()
            Text("\(n) pt").font(.caption.monospacedDigit()).foregroundStyle(.secondary)
          }
          HStack(spacing: 0) {
            ForEach([0.12, 1.0], id: \.self) { light in
              Image(decorative: sample, scale: 1).interpolation(.none).frame(width: 87, height: 84)
                .background(Color(white: light))
            }
          }.clipShape(RoundedRectangle(cornerRadius: 10)).overlay(
            RoundedRectangle(cornerRadius: 10).stroke(Color.line))
          Text(tr(.fixedArt)).font(.caption).foregroundStyle(.secondary).fixedSize(
            horizontal: false, vertical: true)
        }.frame(width: 174, height: 384)
      }
      HStack {
        if !visible {
          Text(tr(.drawSomething)).foregroundStyle(.secondary)
        } else if !ready {
          Label(tr(.faintDraft), systemImage: "exclamationmark.triangle").font(.callout)
            .foregroundStyle(.orange)
        }
        Spacer()
        Button(tr(.cancel)) { if changed { discard = true } else { dismiss() } }.keyboardShortcut(
          .cancelAction)
        Button(tr(.useArtwork)) { save(bitmap) }.keyboardShortcut(.defaultAction).disabled(
          !visible || !changed)
      }
    }.padding(23).background(Color(nsColor: .windowBackgroundColor)).tint(.plume)
      .interactiveDismissDisabled(changed)
      .alert(tr(.discardTitle), isPresented: $discard) {
        Button(tr(.keepDrawing), role: .cancel) {}
        Button(tr(.discard), role: .destructive) { dismiss() }
      }
      .alert(tr(.cannotGenerate), isPresented: $error) { Button(tr(.ok)) {} }
  }
}
