import Foundation

/// Modalità di sessione. Niente materie: si sceglie solo la modalità.
enum Mode: String, Codable, CaseIterable, Identifiable {
    case breve, medio, lungo

    var id: String { rawValue }

    var minutes: Int {
        switch self {
        case .breve: return 25
        case .medio: return 52
        case .lungo: return 90
        }
    }

    var title: String {
        switch self {
        case .breve: return "Breve"
        case .medio: return "Medio"
        case .lungo: return "Lungo"
        }
    }
}

/// Una sessione conclusa (completata o chiusa in anticipo). Solo dati realmente misurati.
struct SessionRecord: Codable, Identifiable {
    var id = UUID()
    var start: Date
    var mode: Mode
    var focusedMinutes: Int
    var completed: Bool
    /// Risposta alla domanda finale. nil se la sessione è stata chiusa in anticipo.
    var touchedPhone: Bool?
    /// Secondi tra l'apertura del popover e "Inizia". nil se non misurabile.
    var startDelay: Double?
    /// Cambi di app durante la sessione. nil se il rilevamento era spento.
    var appSwitches: Int?
}

enum Phase: Equatable {
    case idle
    case running(start: Date, end: Date, mode: Mode)
    case awaitingAnswer(start: Date, mode: Mode)
}

enum Screen {
    case welcome, home, stats, settings
}

enum AppInfo {
    static var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"
    }
}
