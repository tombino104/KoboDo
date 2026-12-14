import Foundation

/// Lingua dell'interfaccia. Di default inglese; "system" segue le preferenze di macOS
/// (italiano se la prima lingua è l'italiano, altrimenti inglese).
enum Lang: String, CaseIterable, Identifiable {
    case system, it, en
    var id: String { rawValue }

    static var stored: Lang {
        Lang(rawValue: Prefs.d.string(forKey: "language") ?? "") ?? .en
    }

    /// Lingua effettiva, mai `.system`.
    static var current: Lang {
        switch stored {
        case .it: return .it
        case .en: return .en
        case .system:
            let first = Locale.preferredLanguages.first ?? "en"
            return first.hasPrefix("it") ? .it : .en
        }
    }

    var label: String {
        switch self {
        case .system: return tr("Sistema", "System")
        case .it: return "Italiano"
        case .en: return "English"
        }
    }
}

/// Ogni testo è scritto in due lingue, una accanto all'altra: niente chiavi da tenere allineate.
func tr(_ it: String, _ en: String) -> String {
    Lang.current == .it ? it : en
}

/// Preferenze. Nelle istantanee di sviluppo si usa un dominio a parte, per non toccare quelle vere.
enum Prefs {
    nonisolated(unsafe) static var d: UserDefaults = .standard
}
