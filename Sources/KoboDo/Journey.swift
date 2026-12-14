import Foundation

/// Il percorso: KoboDo lavora per diventare inutile.
/// Le tappe si calcolano solo dalle risposte vere (sessioni concluse con risposta), dalle più recenti.
/// Se il telefono torna, la tappa torna indietro: niente da difendere, solo quello che succede.
enum Stage: Int, Comparable, CaseIterable {
    case learning, steady, light, free

    static func < (a: Stage, b: Stage) -> Bool { a.rawValue < b.rawValue }

    var title: String {
        switch self {
        case .learning: return tr("Imparare", "Learning")
        case .steady: return tr("Costanza", "Steady")
        case .light: return tr("Leggerezza", "Light touch")
        case .free: return tr("Libero", "Free")
        }
    }
}

/// Un momento del percorso da mostrare una volta, nella schermata iniziale.
enum Milestone: Equatable {
    case steady, light, free, back
}

struct Journey {
    let records: [SessionRecord]
    var now = Date()

    /// Sessioni concluse con risposta, dalla più recente.
    var answered: [SessionRecord] {
        records.filter { $0.completed && $0.touchedPhone != nil }.sorted { $0.start > $1.start }
    }

    private func clean(_ r: ArraySlice<SessionRecord>) -> Int { r.filter { $0.touchedPhone == false }.count }

    /// Regole: 8 su 10, 18 su 20, 27 su 30 in almeno tre settimane con un focus percepito buono.
    var stage: Stage {
        let a = answered
        if a.count >= 30 {
            let last = a.prefix(30)
            let weeks = (last.last.map { now.timeIntervalSince($0.start) } ?? 0) >= 21 * 86400
            let q = last.compactMap(\.quality)
            let goodFocus = q.count < 10 || Double(q.reduce(0, +)) / Double(q.count) >= 3.5
            if clean(last) >= 27 && weeks && goodFocus { return .free }
        }
        if a.count >= 20 && clean(a.prefix(20)) >= 18 { return .light }
        if a.count >= 10 && clean(a.prefix(10)) >= 8 { return .steady }
        return .learning
    }

    /// Il telefono è tornato: almeno 2 volte nelle ultime 6 risposte.
    var slipping: Bool {
        let a = answered.prefix(6)
        return a.count >= 3 && a.filter { $0.touchedPhone == true }.count >= 2
    }

    /// Quanto manca alla tappa dopo, in parole. nil all'ultima.
    var next: String? {
        let a = answered
        switch stage {
        case .learning:
            let n = min(10, a.count)
            return tr("\(clean(a.prefix(10))) su \(n) delle ultime sessioni senza telefono. Servono 8 su 10.",
                      "\(clean(a.prefix(10))) of your last \(n) sessions phone-free. It takes 8 of 10.")
        case .steady:
            let n = min(20, a.count)
            return tr("\(clean(a.prefix(20))) su \(n). Servono 18 su 20.",
                      "\(clean(a.prefix(20))) of your last \(n). It takes 18 of 20.")
        case .light:
            return tr("Servono 27 su 30 sessioni senza telefono, in almeno tre settimane, con un focus buono.",
                      "It takes 27 of 30 sessions phone-free, over at least three weeks, with good focus.")
        case .free:
            return nil
        }
    }
}
