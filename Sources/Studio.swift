import SwiftUI

extension Color {
  static let plume = Color(
    nsColor: NSColor(name: nil) { appearance in
      NSColor(
        rgb: appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? 0xADA5FF : 0x594AD6)
    })
  static let line = Color(nsColor: .separatorColor).opacity(0.68)
  static let panel = Color(nsColor: .controlBackgroundColor)
}
struct IconButton: View {
  let name: String
  let symbol: String
  let action: () -> Void
  init(_ name: String, _ symbol: String, action: @escaping () -> Void) {
    self.name = name
    self.symbol = symbol
    self.action = action
  }
  var body: some View {
    Button(action: action) {
      Image(systemName: symbol).frame(width: 23, height: 24).contentShape(Rectangle())
    }
    .buttonStyle(.borderless).accessibilityLabel(name).help(name)
  }
}
struct Studio: View {
  @ObservedObject var doc: Document
  @State private var selected = 0
  @State private var query = ""
  @State private var customOnly = false
  @State private var confirm = false
  @State private var restore = false
  @State private var importing = false
  @State private var status = false
  @State private var pixel: Role?
  @State private var hotspot = false
  @FocusState private var searching: Bool
  init(doc: Document, initialRole: Int = 0) {
    self.doc = doc
    _selected = State(initialValue: initialRole)
  }
  var role: Role { Role.find(selected) }
  var body: some View {
    VStack(spacing: 0) {
      toolbar
      Divider()
      if doc.conflict {
        HStack(spacing: 10) {
          Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
          Text(tr(.conflictTitle)).fontWeight(.medium)
          Text(tr(.conflictHelp)).foregroundStyle(.secondary).fixedSize(
            horizontal: false, vertical: true)
          Spacer(minLength: 0)
          Button(tr(.checkAgain)) { doc.refresh(force: true) }
          Button(tr(.displaySettings)) { doc.showPointerSettings() }
            .help(tr(.resetColors))
        }.font(.callout).padding(.horizontal, 18).padding(.vertical, 7).frame(minHeight: 40)
          .background(
            Color.orange.opacity(0.09))
      }
      if let error = doc.draftError {
        HStack {
          Label(error, systemImage: "exclamationmark.circle").foregroundStyle(.red).font(.callout)
          Spacer()
          Button(tr(.saveTheme)) { doc.export(nil) }
        }.padding(10)
      }
      HStack(spacing: 0) {
        sidebar.frame(width: 204)
        Divider()
        Field(doc: doc, role: role, hotspot: $hotspot, draw: { pixel = role }, select: select)
          .frame(maxWidth: .infinity, maxHeight: .infinity)
        Divider()
        Inspector(doc: doc, role: role).frame(width: 286).background(Color.panel)
      }
    }
    .frame(minWidth: 925, minHeight: 620)
    .background(Color(nsColor: .windowBackgroundColor))
    .tint(.plume)
    .environment(\.locale, Locale(identifier: LanguageCenter.shared.current.rawValue))
    .disabled(doc.activity != nil)
    .overlay {
      if let busy = doc.activity {
        ZStack {
          Color.black.opacity(0.05).ignoresSafeArea()
          HStack {
            ProgressView().controlSize(.small)
            Text(busy.label)
          }
          .padding(.vertical, 16).padding(.horizontal, 22).background(
            .regularMaterial, in: RoundedRectangle(cornerRadius: 15))
        }
      }
    }
    .sheet(item: $pixel) { r in PixelEditor(doc, r) }
    .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification))
    { _ in doc.refresh() }
    .alert(tr(.applyTitle), isPresented: $confirm) {
      Button(tr(.cancel), role: .cancel) {}
      Button(doc.active ? tr(.applyTheme) : tr(.backupApply)) { doc.system(true) }
    } message: {
      Text(
        (doc.active ? tr(.keepOriginal) : tr(.saveOriginal))
          + "\n\n" + tr(.applyRisk))
    }
    .alert(tr(.restoreTitle), isPresented: $restore) {
      Button(tr(.cancel), role: .cancel) {}
      Button(tr(.restoreAction)) { doc.system(false) }
    } message: {
      Text(tr(.restoreDetail))
    }
    .alert(tr(.replaceDraft), isPresented: $importing) {
      Button(tr(.cancel), role: .cancel) {}
      Button(tr(.saveCurrent)) { doc.export(nil) }
      Button(tr(.chooseFile)) { doc.choose(false, role) }
    }
    .alert(
      tr(.appName),
      isPresented: Binding(get: { doc.message != nil }, set: { if !$0 { doc.message = nil } })
    ) {
      Button(tr(.ok)) { doc.message = nil }
    } message: {
      Text(doc.message ?? "")
    }
  }
  private func select(_ id: Int) {
    searching = false
    hotspot = false
    query = ""
    customOnly = false
    selected = id
  }

  private var toolbar: some View {
    HStack(spacing: 12) {
      Brand()
      InterfaceLanguageMenu()
      Menu {
        Button(tr(.openTheme)) { importing = true }.keyboardShortcut("o")
        Button(tr(.saveTheme)) { doc.export(nil) }.keyboardShortcut("s")
        Divider()
        Button(tr(.importSelected)) { doc.choose(true, role) }
        Button(tr(.exportSelected)) { doc.export(role) }.keyboardShortcut("e")
      } label: {
        Text(tr(.theme))
      }.fixedSize()
      Divider().frame(height: 19).padding(.horizontal, 2)
      HStack(spacing: 5) {
        IconButton(tr(.undoEdit), "arrow.uturn.backward") { doc.step(false) }
          .keyboardShortcut("z").disabled(!doc.display.canUndo)
        IconButton(tr(.redoEdit), "arrow.uturn.forward") { doc.step(true) }
          .keyboardShortcut("z", modifiers: [.command, .shift]).disabled(!doc.display.canRedo)
      }.foregroundStyle(.primary)
      Spacer()
      Button {
        doc.quickCheck()
        status.toggle()
      } label: {
        HStack(spacing: 5) {
          Image(systemName: doc.conflict ? "exclamationmark.triangle" : "info.circle")
          Text(doc.systemLabel)
        }.font(.callout).foregroundStyle(doc.conflict ? Color.orange : Color.secondary)
      }.buttonStyle(.plain).help(tr(.viewStatus)).popover(isPresented: $status, arrowEdge: .bottom)
      {
        RegistrationInfo(doc: doc)
      }
      if doc.active {
        Button(tr(.restoreAction)) { restore = true }.controlSize(.regular)
      }
      Button {
        doc.quickCheck()
        if !doc.conflict { confirm = true }
      } label: {
        Label(tr(.applySystem), systemImage: "arrow.up.right.circle.fill")
          .font(.body.weight(.medium))
      }.controlSize(.large).buttonStyle(.borderedProminent).tint(
        Color(nsColor: NSColor(rgb: 0x5D50D8))
      )
      .disabled(doc.conflict)
    }.padding(.horizontal, 18).frame(height: 57).background(Color.panel)
  }
  private var sidebar: some View {
    let edits = doc.display.edits
    let groups = Role.filtered(query, onlyEdited: customOnly, edits: edits)
    let ids = groups.flatMap { $0.1.map(\.id) }
    return VStack(spacing: 8) {
      HStack(spacing: 6) {
        HStack(spacing: 5) {
          Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
          TextField(tr(.search), text: $query).textFieldStyle(.plain).focused($searching)
            .onSubmit { if let first = ids.first { select(first) } }
            .onExitCommand {
              query = ""
              searching = false
            }
          if !query.isEmpty {
            Button {
              query = ""
            } label: {
              Image(systemName: "xmark.circle.fill")
            }.buttonStyle(.plain).accessibilityLabel(tr(.clearSearch))
          }
        }.padding(.horizontal, 9).frame(height: 30)
          .background(.quaternary.opacity(0.55), in: RoundedRectangle(cornerRadius: 9))
        Toggle(isOn: $customOnly) {
          Image(
            systemName: customOnly
              ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle"
          )
          .font(.system(size: 15)).frame(width: 20)
        }.toggleStyle(.button).buttonStyle(.borderless).help(tr(.editedHelp)).accessibilityLabel(
          tr(.editedOnly))
      }.padding(.horizontal, 13).padding(.top, 15)
        .background(Button("") { searching = true }.keyboardShortcut("f").hidden())
      if customOnly || !query.isEmpty {
        HStack {
          Text(
            customOnly
              ? tr(.edits, ids.count) : (ids.count == 1 ? tr(.oneResult) : tr(.results, ids.count))
          ).foregroundStyle(.secondary)
          Spacer()
          Button(tr(.showAll)) {
            query = ""
            customOnly = false
          }.buttonStyle(.link)
        }.font(.callout).padding(.horizontal, 16)
      }
      if ids.isEmpty {
        VStack(spacing: 8) {
          Image(systemName: customOnly ? "slider.horizontal.3" : "magnifyingglass").font(.title2)
          Text(customOnly && query.isEmpty ? tr(.noEdits) : tr(.noMatches)).font(.callout)
        }.foregroundStyle(.secondary).padding(.top, 32)
        Spacer()
      } else {
        ScrollViewReader { reader in
          ScrollView {
            LazyVStack(alignment: .leading, spacing: 2) {
              ForEach(groups.indices, id: \.self) { index in
                let section = groups[index]
                Text(section.0).font(.system(size: 12, weight: .medium)).foregroundStyle(.secondary)
                  .padding(.leading, 11).padding(.top, 10).padding(.bottom, 3)
                ForEach(section.1) { r in
                  Button {
                    selected = r.id
                    hotspot = false
                    searching = false
                  } label: {
                    HStack(spacing: 9) {
                      LibraryGlyph(role: r, node: doc.node(r))
                      Text(r.name).lineLimit(1).minimumScaleFactor(0.82).fontWeight(
                        r.id == selected ? .semibold : .regular)
                      Spacer(minLength: 0)
                      if edits.contains(r.id) {
                        Image(
                          systemName: doc.node(r).stamp != nil
                            ? "photo"
                            : doc.node(r).local ? "slider.horizontal.3" : "scope"
                        )
                        .font(.caption).help(tr(.hasEdits))
                      }
                    }.frame(height: 34).padding(.horizontal, 9).contentShape(Rectangle())
                      .foregroundStyle(r.id == selected ? Color.plume : .primary)
                      .background(
                        r.id == selected ? Color.plume.opacity(0.13) : Color.clear,
                        in: RoundedRectangle(cornerRadius: 9))
                  }.buttonStyle(.plain).id(r.id).accessibilityAddTraits(
                    r.id == selected ? .isSelected : [])
                }
              }
            }.padding(.horizontal, 10).padding(.bottom, 15)
          }.onChange(of: selected) { _, value in reader.scrollTo(value) }
            .onChange(of: query) { _, value in
              if let target = value.isEmpty ? selected : ids.first { reader.scrollTo(target) }
            }
            .onChange(of: customOnly) { _, filtered in if !filtered { reader.scrollTo(selected) } }
            .focusable().onMoveCommand { direction in
              guard direction == .up || direction == .down, !ids.isEmpty else { return }
              let index = ids.firstIndex(of: selected) ?? -1
              selected = ids[min(ids.count - 1, max(0, index + (direction == .up ? -1 : 1)))]
              hotspot = false
            }
        }
      }
    }.background(Color.panel.opacity(0.48))
  }
}

private struct Brand: View {
  var body: some View {
    HStack(spacing: 8) {
      ZStack {
        RoundedRectangle(cornerRadius: 8).fill(
          LinearGradient(
            colors: [
              Color(nsColor: NSColor(rgb: 0x9889FA)), Color(nsColor: NSColor(rgb: 0x4C3AC9)),
            ], startPoint: .topLeading, endPoint: .bottomTrailing))
        Glyph(
          t: Theme(base: Palette(ink: 0xffffff, edge: 0xffffff, accent: 0x5D50D8, weight: 0.6)),
          r: .find(0), size: 22
        ).equatable()
        Circle().fill(Color(nsColor: NSColor(rgb: 0x8DFFDF))).frame(width: 5, height: 5).offset(
          x: 6, y: -6)
      }.frame(width: 28, height: 28)
      Text(tr(.appName)).font(.system(size: 17, weight: .bold)).fixedSize()
    }
  }
}

private struct RegistrationInfo: View {
  @ObservedObject var doc: Document
  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Label(doc.systemLabel, systemImage: "cursorarrow").font(.headline)
      if doc.conflict {
        Text(PointerSettings.guidance)
      } else if doc.applied == nil && doc.audit == .unknown {
        Text(doc.active ? tr(.hasBackup) : tr(.previewDetail))
      } else {
        if doc.applied == nil {
          Text(tr(.draftOnly))
        } else if doc.display.differs {
          Text(tr(.previousTheme))
        }
        switch doc.audit {
        case .checked(let changed):
          let names = Engine.targets.filter { changed.contains($0.0) }.map { $0.1.name }
          Text(tr(.matches, Engine.targets.count - changed.count, Engine.targets.count))
            .monospacedDigit()
          if !names.isEmpty {
            Text(
              Set(names).sorted().joined(
                separator: LanguageCenter.shared.current == .chinese ? "、" : ", ")
            ).foregroundStyle(.secondary)
          }
          Text(tr(.customPointers)).foregroundStyle(.secondary)
        case .unavailable: Text(tr(.readIncomplete))
        case .unknown: Text(tr(.unchecked))
        }
      }
      if doc.active || doc.conflict {
        Button(doc.applied == nil && !doc.conflict ? tr(.checkDraft) : tr(.checkAgain)) {
          doc.refresh(force: true)
        }
        .disabled(doc.checking)
      }
    }.font(.callout).frame(width: 260, alignment: .leading).fixedSize(
      horizontal: false, vertical: true
    ).padding(18)
  }
}

private struct LibraryGlyph: View {
  let role: Role
  let node: RoleDisplay
  var body: some View {
    Glyph(t: node.image(role, thumbnail: true), r: role, size: 25, shadow: true).equatable()
  }
}

private struct InterfaceLanguageMenu: View {
  private let center = LanguageCenter.shared
  var body: some View {
    Menu {
      Picker(tr(.language), selection: Binding(get: { center.choice }, set: { center.choose($0) }))
      {
        ForEach(LanguageChoice.allCases, id: \.self) { choice in Text(choice.title).tag(choice) }
      }.pickerStyle(.inline).labelsHidden()
    } label: {
      Image(systemName: "globe").frame(width: 22, height: 22)
    }.menuIndicator(.hidden).fixedSize().accessibilityLabel(tr(.language))
      .accessibilityValue(center.choice.title).help(tr(.languageHelp))
  }
}
