import SwiftUI

private enum Backdrop: Int, CaseIterable {
  case landscape, paper, night, split
  var name: String { [tr(.landscape), tr(.light), tr(.dark), tr(.split)][rawValue] }
  var symbol: String { ["mountain.2", "sun.max", "moon", "circle.lefthalf.filled"][rawValue] }
}
private struct BackgroundArt: View, Equatable {
  let mode: Backdrop
  let dark: Bool
  private var night: Color { Color(nsColor: NSColor(rgb: 0x171923)) }
  var body: some View {
    switch mode {
    case .paper: Color.white
    case .night: night
    case .split:
      HStack(spacing: 0) {
        Color.white
        night
      }
    case .landscape:
      Canvas { ctx, size in
        let w = size.width
        let h = size.height
        func point(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x * w, y: y * h) }
        func gradient(_ colors: [Int], _ start: CGPoint, _ end: CGPoint) -> GraphicsContext.Shading
        {
          .linearGradient(
            Gradient(colors: colors.map { Color(nsColor: NSColor(rgb: $0)) }), startPoint: start,
            endPoint: end)
        }
        ctx.fill(
          Path(CGRect(origin: .zero, size: size)),
          with: gradient(
            dark ? [0x101C36, 0x242947, 0x483962] : [0xD5EDFF, 0xEBEEFF, 0xFDE5EF],
            .zero, point(1, 0.84)))
        var sweep = Path()
        sweep.move(to: point(-0.1, 0.40))
        sweep.addCurve(
          to: point(1.1, 0.22), control1: point(0.37, 1.36), control2: point(0.64, 0.12))
        sweep.addLine(to: point(1.1, 1.1))
        sweep.addLine(to: point(-0.1, 1.1))
        sweep.closeSubpath()
        ctx.fill(
          sweep,
          with: gradient(
            dark ? [0x193757, 0x32325D, 0x594F86] : [0xAADCE9, 0xCCD3FF, 0xDAC2F6], point(0, 1),
            point(1, 0.25)))
        var band = Path()
        band.move(to: point(-0.1, 0.88))
        band.addCurve(
          to: point(1.1, 0.45), control1: point(0.45, 0.28), control2: point(0.70, 1.10))
        band.addLine(to: point(1.1, 1.1))
        band.addLine(to: point(-0.1, 1.1))
        band.closeSubpath()
        ctx.fill(
          band,
          with: gradient(
            dark ? [0x225069, 0x2E3965, 0x30274F] : [0xB8F0EE, 0xBECEFF, 0xB1A5F4], point(0, 0.74),
            point(1, 1)))
        var ridge = Path()
        ridge.move(to: point(-0.1, 1.04))
        ridge.addCurve(
          to: point(1.1, 0.51), control1: point(0.53, 0.93), control2: point(0.65, 0.33))
        ridge.addLine(to: point(1.1, 1.1))
        ridge.addLine(to: point(-0.1, 1.1))
        ridge.closeSubpath()
        ctx.fill(
          ridge,
          with: gradient(
            dark ? [0x30496B, 0x252950, 0x3B3261] : [0xADCDF6, 0xB6BDF7, 0xCEC5FC], point(0.1, 1),
            point(1, 0.7)))
      }
    }
  }
}

struct Field: View {
  @ObservedObject var doc: Document
  let role: Role
  @Binding var hotspot: Bool
  let draw: () -> Void
  let select: (Int) -> Void
  @State private var mode = Backdrop.landscape
  @State private var actual = false
  @Environment(\.colorScheme) var scheme
  private var theme: Theme { doc.node(role).pointer(role) }
  private var isImage: Bool { theme.stamps[role.id] != nil }
  private var follows: Bool { !doc.node(role).local }
  var body: some View {
    VStack(spacing: 14) {
      HStack(spacing: 8) {
        VStack(alignment: .leading, spacing: 3) {
          Text(role.name).font(.system(size: 19, weight: .semibold)).lineLimit(2).fixedSize(
            horizontal: false, vertical: true
          )
          .minimumScaleFactor(0.8)
          Text(
            (isImage ? tr(.image) : tr(.vector)) + "  ·  "
              + (follows ? tr(.following) : tr(.individual))
          ).font(.caption)
            .foregroundStyle(.secondary)
        }
        Spacer(minLength: 0)
        Toggle(isOn: $hotspot) { Label(tr(.hotspot), systemImage: "scope") }.toggleStyle(.button)
          .help(
            tr(.hotspotHelp))
        Button(action: draw) { Label(tr(.draw), systemImage: "pencil.tip") }.help(tr(.drawHelp))
        Menu {
          Button(tr(.importPNG)) { doc.choose(true, role) }
          Button(tr(.exportPNG)) { doc.export(role) }
          if isImage {
            Divider()
            Button(tr(.resetArtwork)) { doc.resetImage(role) }
          }
          if theme.points[role.id] != nil {
            Button(tr(.resetPoint)) { doc.theme.points[role.id] = nil }
          }
        } label: {
          Image(systemName: "ellipsis.circle")
        }.menuIndicator(.hidden).fixedSize()
          .accessibilityLabel(tr(.imageMenu)).help(tr(.imageHelp))
      }
      GeometryReader { geo in
        let width = geo.size.width
        let height = geo.size.height
        let d =
          hotspot
          ? max(48, min(width * 0.72, height - 108))
          : (actual ? Double(theme.side(role)) : min(504, min(width * 0.66, height * 0.72)))
        ZStack {
          BackgroundArt(mode: mode, dark: scheme == .dark).equatable()
          Glyph(t: theme, r: role, size: d, shadow: !actual && !hotspot).equatable()
          if hotspot {
            PointEditor(doc: doc, role: role, side: d)
          } else {
            HoverZone(theme: theme, role: role, deferred: doc.display.dragging)
          }
          VStack {
            Spacer()
            HStack {
              if hotspot {
                HitCoordinates(doc: doc, role: role)
              } else {
                Text(
                  "\(theme.side(role)) pt   ·   \(Int((theme.style(role).opacity*100).rounded()))%"
                )
                .font(.system(size: 12, weight: .medium).monospacedDigit())
                .padding(.horizontal, 10).frame(height: 26).background(
                  .regularMaterial, in: Capsule()
                )
                .allowsHitTesting(false)
              }
              Spacer(minLength: 3)
              if !hotspot {
                Picker(tr(.scale), selection: $actual) {
                  Text(tr(.fit)).tag(false)
                  Text("1:1").tag(true)
                }
                .labelsHidden().pickerStyle(.segmented).frame(width: 104).help(tr(.scaleHelp))
              }
            }
          }.padding(13)
          VStack {
            HStack {
              Spacer()
              HStack(spacing: 2) {
                ForEach(Backdrop.allCases, id: \.rawValue) { option in
                  Button {
                    mode = option
                  } label: {
                    Image(systemName: option.symbol).font(.system(size: 13, weight: .medium))
                      .frame(width: 29, height: 25)
                      .foregroundStyle(option == mode ? Color.plume : .primary)
                      .background(
                        option == mode ? Color.panel : .clear, in: RoundedRectangle(cornerRadius: 7)
                      )
                      .contentShape(Rectangle())
                  }.buttonStyle(.plain).help(option.name).accessibilityLabel(option.name)
                    .accessibilityAddTraits(option == mode ? .isSelected : [])
                }
              }.padding(3).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
            }
            Spacer()
          }.padding(12)
        }.frame(width: width, height: height)
          .clipShape(RoundedRectangle(cornerRadius: 17))
          .overlay(
            RoundedRectangle(cornerRadius: 17).strokeBorder(Color.primary.opacity(0.08))
              .allowsHitTesting(false))
      }
      HStack {
        Text(tr(.trials)).font(.headline)
        Spacer()
        Text(tr(.trialHelp)).foregroundStyle(.secondary).font(.caption)
      }.padding(.top, 4)
      LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 9), count: 3), spacing: 9)
      {
        ForEach([0, 1, 13, 12, 19, 42], id: \.self) { id in
          let r = Role.find(id)
          Trial(doc: doc, role: r, selected: role.id == id) { select(id) }
        }
      }
    }.padding(.horizontal, 21).padding(.vertical, 18)
      .onChange(of: role.id) { _, _ in hotspot = false }
  }
}

private struct Trial: View {
  let doc: Document
  private var theme: Theme {
    if let held = doc.display.heldTheme { return held }
    var t = doc.node(role).pointer(role)
    if role.id == 12 {
      let hand = Role.find(11)
      let other = doc.node(hand)
      t.local[11] = other.style
      t.points[11] = other.point
      t.stamps[11] = other.stamp
    }
    return t
  }
  let role: Role
  let selected: Bool
  let action: () -> Void
  @State private var hover = false
  var body: some View {
    Button(action: action) {
      HStack(spacing: 6) {
        Glyph(t: theme, r: role, size: 29, shadow: true).equatable()
        Text(role.name).font(.callout.weight(.medium)).lineLimit(1).minimumScaleFactor(0.82)
      }.frame(maxWidth: .infinity).frame(height: 58)
        .contentShape(Rectangle())
        .background(
          hover ? Color.plume.opacity(0.09) : Color.panel, in: RoundedRectangle(cornerRadius: 12)
        )
        .overlay(
          RoundedRectangle(cornerRadius: 12).strokeBorder(
            selected || hover ? Color.plume.opacity(0.65) : .primary.opacity(0.09),
            lineWidth: selected ? 1.5 : 1))
    }.buttonStyle(.plain)
      .overlay(
        HoverZone(
          theme: theme, role: role, pressed: role.id == 12 ? .find(11) : nil,
          deferred: doc.display.dragging, choose: action)
      )
      .onHover { hover = $0 }
      .accessibilityLabel(tr(.selectRole, role.name)).help(tr(.editRole, role.name))
  }
}

private struct HitCoordinates: View {
  @ObservedObject var doc: Document
  let role: Role
  func step(_ axis: String) -> some View {
    let p = doc.node(role).pointer(role).hotspot(role)
    let n = doc.node(role).image(role).side(role)
    let b = Binding<Int>(
      get: { Int(axis == "X" ? p.x : p.y) },
      set: { v in
        doc.theme.setHotspot(role, x: axis == "X" ? v : Int(p.x), y: axis == "Y" ? v : Int(p.y))
      })
    return Stepper(value: b, in: 0...(n - 1)) {
      Text("\(axis) \(b.wrappedValue)").monospacedDigit()
    }.fixedSize()
  }
  var body: some View {
    HStack(spacing: 9) {
      step("X")
      step("Y")
      Button(tr(.reset)) { doc.theme.points[role.id] = nil }.disabled(doc.node(role).point == nil)
    }.font(.callout).padding(.horizontal, 10).padding(.vertical, 5).background(
      .regularMaterial, in: RoundedRectangle(cornerRadius: 10))
  }
}
private struct PointEditor: View {
  @ObservedObject var doc: Document
  let role: Role
  let side: Double
  var body: some View {
    let p = doc.node(role).pointer(role).hotspot(role)
    let n = doc.node(role).image(role).side(role)
    let step = side / Double(n)
    Rectangle().fill(Color.clear).frame(width: side, height: side)
      .overlay(
        Rectangle().strokeBorder(
          Color.secondary.opacity(0.65), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
      )
      .overlay(alignment: .topLeading) {
        Circle().stroke(.white, lineWidth: 5).frame(width: 14, height: 14)
          .overlay(Circle().stroke(.red, lineWidth: 2.5))
          .offset(x: p.x * step - 7, y: p.y * step - 7).allowsHitTesting(false)
      }
      .contentShape(Rectangle())
      .gesture(
        DragGesture(minimumDistance: 0).onChanged { event in
          doc.beginGesture()
          let x = min(n - 1, max(0, Int(event.location.x / step)))
          let y = min(n - 1, max(0, Int(event.location.y / step)))
          if doc.theme.hotspot(role) != CGPoint(x: x, y: y) {
            doc.theme.setHotspot(role, x: x, y: y)
          }
        }.onEnded { _ in doc.endGesture() }
      )
      .onDisappear { doc.endGesture() }
      .help(tr(.pointHelp))
  }
}
