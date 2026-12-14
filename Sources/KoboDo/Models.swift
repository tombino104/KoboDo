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

    /// Pausa di partenza dopo la sessione, in minuti (Pomodoro, DeskTime, cicli di 90 minuti).
    /// Si cambia nelle Impostazioni: vedi `Store.breakMinutes(_:)`.
    var defaultBreak: Int {
        switch self {
        case .breve: return 5
        case .medio: return 17
        case .lungo: return 20
        }
    }

    var title: String {
        switch self {
        case .breve: return tr("Breve", "Short")
        case .medio: return tr("Medio", "Medium")
        case .lungo: return tr("Lungo", "Long")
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
    /// Secondi tra l'apertura del pannello e l'inizio. nil se non misurabile.
    var startDelay: Double?
    /// Cambi di app durante la sessione. nil se il rilevamento era spento.
    var appSwitches: Int?
    /// Pausa dopo la sessione: true fatta, false saltata, nil non proposta.
    var tookBreak: Bool?
    /// Qualità del focus, da 1 a 5 stelle, dichiarata onestamente. nil se non chiesta.
    var quality: Int?
}

enum Phase: Equatable {
    case idle
    case running(start: Date, end: Date, mode: Mode)
    case awaitingAnswer(start: Date, mode: Mode)
    /// La sessione è registrata: si propone la pausa.
    case breakOffer(mode: Mode, record: UUID)
    case resting(start: Date, end: Date, record: UUID)
}

/// La sessione in corso, salvata su disco: sopravvive a chiusure, crash e riavvii.
struct ActiveSession: Codable {
    var start: Date
    var end: Date
    var mode: Mode
    var awaitingAnswer: Bool
    var startDelay: Double?
    var appSwitches: Int?
    /// Se presente, è una pausa in corso (start/end sono quelli della pausa).
    var restingRecord: UUID?
}

enum Screen: Hashable {
    case welcome, home, stats, settings
}

/// Come si vede quanto manca, a pannello aperto. Si sceglie nelle impostazioni.
enum Indicator: String, CaseIterable, Identifiable {
    case ring, fill, bar
    var id: String { rawValue }
    var title: String {
        switch self {
        case .ring: return tr("Anello", "Ring")
        case .fill: return tr("Riempimento", "Fill")
        case .bar: return tr("Barra", "Bar")
        }
    }
}

enum AppInfo {
    static var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"
    }
}
