import Foundation
import Observation

enum AppLanguage: String, CaseIterable {
  case english = "en"
  case chinese = "zh-Hans"

  static func bestMatch(_ preferred: [String]) -> AppLanguage {
    for entry in preferred {
      switch entry.lowercased().split(whereSeparator: { $0 == "-" || $0 == "_" }).first {
      case "zh": return .chinese
      case "en": return .english
      default: continue
      }
    }
    return .english
  }
}

enum LanguageChoice: String, CaseIterable {
  case system
  case english = "en"
  case chinese = "zh-Hans"
  var title: String {
    switch self {
    case .system: return tr(.automatic)
    case .english: return "English"
    case .chinese: return "简体中文"
    }
  }
  func resolved(_ preferred: [String]) -> AppLanguage {
    AppLanguage(rawValue: rawValue) ?? .bestMatch(preferred)
  }
}

extension Notification.Name {
  static let plumeLanguageChanged = Notification.Name("PlumeStudio.languageChanged")
}

// UserDefaults stores only the app preference. The command-line override is
// process-local and never changes AppleLanguages, a theme or a system cursor.
@Observable final class LanguageCenter {
  static let shared = LanguageCenter()
  static let key = "PlumeInterfaceLanguage"
  private(set) var choice: LanguageChoice
  private(set) var language: AppLanguage
  @ObservationIgnored private let lock = NSLock()
  @ObservationIgnored private var backgroundLanguage: AppLanguage

  private init() {
    let selection =
      LanguageChoice(rawValue: UserDefaults.standard.string(forKey: Self.key) ?? "") ?? .system
    let resolved = selection.resolved(Locale.preferredLanguages)
    choice = selection
    language = resolved
    backgroundLanguage = resolved
  }

  var current: AppLanguage {
    if Thread.isMainThread { return language }
    return lock.withLock { backgroundLanguage }
  }

  func choose(_ selection: LanguageChoice, persist: Bool = true) {
    precondition(Thread.isMainThread)
    let resolved = selection.resolved(Locale.preferredLanguages)
    if persist {
      if selection == .system {
        UserDefaults.standard.removeObject(forKey: Self.key)
      } else {
        UserDefaults.standard.set(selection.rawValue, forKey: Self.key)
      }
    }
    guard choice != selection || language != resolved else { return }
    lock.withLock { backgroundLanguage = resolved }
    choice = selection
    language = resolved
    NotificationCenter.default.post(name: .plumeLanguageChanged, object: nil)
  }
}

enum LocalText {
  static let tables: [AppLanguage: [String: String]] = {
    let root: URL
    if Bundle.main.bundleURL.pathExtension == "app" {
      root = Bundle.main.resourceURL!
    } else {
      // Test runners and graphics tools run from the repository root.
      root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent(
        "Resources")
    }
    return Dictionary(
      uniqueKeysWithValues: AppLanguage.allCases.map { language in
        let url = root.appendingPathComponent(language.rawValue + ".lproj/Localizable.strings")
        let dictionary = (try? Data(contentsOf: url)).flatMap {
          try? PropertyListSerialization.propertyList(from: $0, format: nil) as? [String: String]
        }
        return (language, dictionary ?? [:])
      })
  }()
  static func string(_ key: Phrase, in language: AppLanguage) -> String {
    tables[language]?[key.rawValue] ?? tables[.english]?[key.rawValue] ?? key.rawValue
  }
}

func tr(_ key: Phrase, _ arguments: Any...) -> String {
  var result = LocalText.string(key, in: LanguageCenter.shared.current)
  for (index, arg) in arguments.enumerated() {
    result = result.replacingOccurrences(of: "{\(index)}", with: String(describing: arg))
  }
  return result
}
