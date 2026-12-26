import SwiftUI

extension Document {
  func resetImage(_ role: Role) {
    var edit = theme
    edit.stamps[role.id] = nil
    edit.points[role.id] = nil
    theme = edit
  }
  func follow(_ role: Role) {
    endGesture()
    theme.local[role.id] = nil
  }
}

struct Inspector: View {
  @ObservedObject var doc: Document
  let role: Role
  @State private var single = false
  private var fixed: Bool { doc.node(role).local }
  private var custom: Bool { doc.node(role).stamp != nil }
  private var isRaster: Bool { single && custom }
  private var style: Palette {
    get { single ? doc.node(role).style : doc.display.base }
    nonmutating set {
      guard style != newValue else { return }
      if single { doc.theme.local[role.id] = newValue } else { doc.theme.base = newValue }
    }
  }
  private func binding<T>(_ key: WritableKeyPath<Palette, T>) -> Binding<T> {
    Binding(get: { style[keyPath: key] }, set: { style[keyPath: key] = $0 })
  }
  private var sliders: some View {
    VStack(spacing: 14) {
      header(tr(.sizes))
      amount(tr(.size), \.size, 20...64, 1, "pt")
      amount(tr(.opacity), \.opacity, 0.2...1, 0.01, "%")
      if !isRaster { amount(tr(.weight), \.weight, 0.5...3, 0.1, "") }
    }
  }
  private func amount(
    _ title: String, _ field: WritableKeyPath<Palette, Double>, _ bounds: ClosedRange<Double>,
    _ increment: Double, _ unit: String
  ) -> some View {
    let b = binding(field)
    let value = b.wrappedValue
    let text =
      unit == "%"
      ? "\(Int((value*100).rounded()))%"
      : unit == "pt" ? "\(Int(value.rounded())) pt" : String(format: "%.1f", value)
    return VStack(spacing: 4) {
      HStack {
        Text(title)
        Spacer()
        Text(text).font(.system(size: 12, weight: .medium).monospacedDigit()).foregroundStyle(
          .secondary)
      }
      Slider(
        value: Binding(
          get: { b.wrappedValue },
          set: { v in
            let snapped = min(
              bounds.upperBound, max(bounds.lowerBound, ((v / increment).rounded() * increment)))
            if abs(b.wrappedValue - snapped) > 0.00001 { b.wrappedValue = snapped }
          }), in: bounds,
        onEditingChanged: { moving in
          if moving { doc.beginGesture() } else { doc.endGesture() }
        }
      ) { Text(title) }
      .labelsHidden().accessibilityValue(text)
      .accessibilityAdjustableAction { direction in
        b.wrappedValue = min(
          bounds.upperBound,
          max(
            bounds.lowerBound, b.wrappedValue + (direction == .increment ? increment : -increment)))
      }
      .onDisappear { doc.endGesture() }
    }
  }
  private func header(_ title: String) -> some View {
    Text(title).font(.system(size: 13, weight: .semibold)).frame(
      maxWidth: .infinity, alignment: .leading)
  }
  private func preset(_ i: Int) -> Palette {
    var current = Palette.sets[i]
    current.accentEnabled = style.accentEnabled
    return current
  }
  private var presets: some View {
    let names = [tr(.iris), tr(.graphite), tr(.coral), tr(.mint), tr(.snow)]
    return VStack(spacing: 11) {
      header(tr(.presets))
      HStack(spacing: 7) {
        ForEach(0..<5, id: \.self) { i in
          let p = preset(i)
          let current = p == style
          Button {
            doc.endGesture()
            style = p
          } label: {
            VStack(spacing: 6) {
              Glyph(t: Theme(base: p), r: .find(0), size: 31, shadow: true).equatable()
                .frame(maxWidth: .infinity).frame(height: 43)
                .background(
                  Color(nsColor: NSColor(rgb: p.ink)).opacity(i == 4 ? 0.06 : 0.11),
                  in: RoundedRectangle(cornerRadius: 10)
                )
                .overlay(
                  RoundedRectangle(cornerRadius: 10).strokeBorder(
                    current ? Color.plume : .primary.opacity(0.08), lineWidth: current ? 2 : 1))
              Text(names[i]).font(.system(size: 12, weight: current ? .semibold : .regular))
                .lineLimit(1).minimumScaleFactor(0.82)
                .foregroundStyle(current ? Color.plume : .secondary)
            }.contentShape(Rectangle())
          }.buttonStyle(.plain).help(tr(.loadPreset, names[i])).accessibilityAddTraits(
            current ? .isSelected : [])
        }
      }
      if !single || role.hasArrow {
        HStack(spacing: 8) {
          Text(tr(.arrowShape)).fixedSize()
          Spacer(minLength: 0)
          Picker(tr(.arrowShape), selection: binding(\.shape)) {
            Text(tr(.classic)).tag(0)
            Text(tr(.wing)).tag(1)
            Text(tr(.tail)).tag(2)
          }.labelsHidden().pickerStyle(.segmented).id(LanguageCenter.shared.current)
        }.padding(.top, 4)
      }
    }
  }
  private var colors: some View {
    VStack(spacing: 11) {
      header(tr(.colors))
      PaintRow(name: tr(.fill), value: binding(\.ink))
      PaintRow(name: tr(.outline), value: binding(\.edge))
      PaintRow(name: tr(.accent), value: binding(\.accent), enabled: binding(\.accentEnabled))
    }
  }
  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      Picker(tr(.scope), selection: $single) {
        Text(tr(.all)).tag(false)
        Text(tr(.single)).tag(true)
      }.labelsHidden().pickerStyle(.segmented).controlSize(.large).id(LanguageCenter.shared.current)
        .frame(maxWidth: .infinity).padding(.horizontal, 17).padding(
          .top, 18
        ).padding(.bottom, 12)
      ScrollView {
        VStack(alignment: .leading, spacing: 17) {
          if fixed {
            HStack {
              Label(single ? tr(.ownStyle) : tr(.independent), systemImage: "link.badge.plus").font(
                .caption)
              Spacer(minLength: 0)
              Button(tr(.followAction)) {
                doc.follow(role)
                single = false
              }.buttonStyle(.link).font(.callout).fixedSize()
            }
          }
          if custom {
            HStack {
              Text(tr(.stampNotice)).font(.caption).foregroundStyle(.secondary).fixedSize(
                horizontal: false, vertical: true)
              Spacer()
              Button(tr(.restoreVector)) { doc.resetImage(role) }.help(tr(.resetHelp))
            }
          }
          if !isRaster {
            presets
            Divider()
            colors.id(single ? role.id : -1)
            Divider()
          }
          sliders
          ActualSize(role: role, node: doc.node(role))
        }.padding(.horizontal, 19).padding(.top, 5).padding(.bottom, 18)
      }
    }
    .onAppear { single = fixed || custom }
    .onChange(of: role.id) { _, _ in single = fixed || custom }
    .onChange(of: custom) { _, v in if v { single = true } }
    .onChange(of: fixed) { _, v in if !v && !custom { single = false } }
  }
}

private struct PaintRow: View {
  let name: String
  @Binding var value: Int
  var enabled: Binding<Bool>? = nil
  @State private var text = ""
  @FocusState private var editing: Bool
  private var active: Bool { enabled?.wrappedValue ?? true }
  private var code: String { String(format: "#%06X", value) }
  private func commit() {
    let raw = text.trimmingCharacters(in: .whitespacesAndNewlines)
    let digits = raw.hasPrefix("#") ? String(raw.dropFirst()) : raw
    if digits.count == 6, digits.allSatisfy({ $0.isHexDigit }), let n = Int(digits, radix: 16) {
      value = n
    } else if !raw.isEmpty {
      NSSound.beep()
    }
    text = code
  }
  var body: some View {
    HStack(spacing: 9) {
      if let enabled {
        Toggle(tr(.accent), isOn: enabled).toggleStyle(.checkbox).help(tr(.accentHelp))
      } else {
        Text(name)
      }
      Spacer()
      if active {
        TextField(
          tr(.hexField, name), text: Binding(get: { editing ? text : code }, set: { text = $0 })
        )
        .textFieldStyle(.plain).multilineTextAlignment(.trailing).focused($editing)
        .font(.system(size: 12, design: .monospaced)).foregroundStyle(.secondary)
        .frame(width: 74, height: 24).padding(.horizontal, 6)
        .background(.quaternary.opacity(0.43), in: RoundedRectangle(cornerRadius: 6))
        .onChange(of: editing) { _, focus in if focus { text = code } else { commit() } }
        .onSubmit { editing = false }
        .onExitCommand {
          text = code
          editing = false
        }
        .help(tr(.hexHelp))
        ColorPicker(
          name,
          selection: Binding(
            get: { Color(nsColor: NSColor(rgb: value)) }, set: { value = NSColor($0).rgb }),
          supportsOpacity: false
        ).labelsHidden()
      } else {
        Text(tr(.off)).foregroundStyle(.secondary).font(.callout)
      }
    }.frame(height: 26)
  }
}

private struct ActualSize: View {
  let role: Role
  let node: RoleDisplay
  var body: some View {
    let t = node.image(role)
    let size = Double(t.side(role))
    HStack(spacing: 0) {
      ForEach([0.99, 0.125], id: \.self) { level in
        Glyph(t: t, r: role, size: size).equatable().frame(maxWidth: .infinity).frame(height: 68)
          .background(Color(white: level))
      }
    }.clipShape(RoundedRectangle(cornerRadius: 10))
      .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.line))
      .help(tr(.sampleHelp))
      .accessibilityElement().accessibilityLabel(tr(.sampleHelp))
  }
}
