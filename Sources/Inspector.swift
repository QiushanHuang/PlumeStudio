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
      header("尺寸与透明度")
      amount("大小", \.size, 20...64, 1, "pt")
      amount("不透明度", \.opacity, 0.2...1, 0.01, "%")
      if !isRaster { amount("描边宽度", \.weight, 0.5...3, 0.1, "") }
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
    let names = ["鸢尾", "石墨", "珊瑚", "薄荷", "初雪"]
    return VStack(spacing: 11) {
      header("风格预设")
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
                .foregroundStyle(current ? Color.plume : .secondary)
            }.contentShape(Rectangle())
          }.buttonStyle(.plain).help("载入" + names[i] + "的外观参数，保留点缀开关").accessibilityAddTraits(
            current ? .isSelected : [])
        }
      }
      if !single || role.hasArrow {
        Picker("箭头", selection: binding(\.shape)) {
          Text("经典").tag(0)
          Text("纸翼").tag(1)
          Text("燕尾").tag(2)
        }.pickerStyle(.segmented).padding(.top, 4)
      }
    }
  }
  private var colors: some View {
    VStack(spacing: 11) {
      header("颜色")
      PaintRow(name: "填色", value: binding(\.ink))
      PaintRow(name: "描边", value: binding(\.edge))
      PaintRow(name: "点缀", value: binding(\.accent), enabled: binding(\.accentEnabled))
    }
  }
  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      Picker("编辑范围", selection: $single) {
        Text("整套样式").tag(false)
        Text("仅此光标").tag(true)
      }.labelsHidden().pickerStyle(.segmented).controlSize(.large).padding(.horizontal, 17).padding(
        .top, 18
      ).padding(.bottom, 12)
      ScrollView {
        VStack(alignment: .leading, spacing: 17) {
          if fixed {
            HStack {
              Label(single ? "已单独设置" : "当前光标不随整套变化", systemImage: "link.badge.plus").font(.caption)
              Spacer(minLength: 0)
              Button("跟随整套") {
                doc.follow(role)
                single = false
              }.buttonStyle(.link).font(.callout)
            }
          }
          if custom {
            HStack {
              Text("图片保留原色，仅调整尺寸与透明度。").font(.caption).foregroundStyle(.secondary).fixedSize(
                horizontal: false, vertical: true)
              Spacer()
              Button("恢复矢量") { doc.resetImage(role) }.help("移除单项图片和自定点击点，可撤销")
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
        Toggle("点缀", isOn: enabled).toggleStyle(.checkbox).help("关闭装饰，保留必要的操作符号")
      } else {
        Text(name)
      }
      Spacer()
      if active {
        TextField(name + "色值", text: Binding(get: { editing ? text : code }, set: { text = $0 }))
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
          .help("输入六位十六进制颜色值")
        ColorPicker(
          name,
          selection: Binding(
            get: { Color(nsColor: NSColor(rgb: value)) }, set: { value = NSColor($0).rgb }),
          supportsOpacity: false
        ).labelsHidden()
      } else {
        Text("已关闭").foregroundStyle(.secondary).font(.callout)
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
      .help("实际大小 · 浅色与深色背景")
      .accessibilityElement().accessibilityLabel("实际大小，浅色与深色背景")
  }
}
