import Foundation

/// Tutte le statistiche sono calcolate dai record e non inventano nulla:
/// se un dato non è stato misurato, resta nil e la riga non compare.
struct Stats {
    let records: [SessionRecord]
    var now = Date()
    private var cal: Calendar { Calendar.current }

    // MARK: Sessioni

    var total: Int { records.count }
    var completed: Int { records.filter(\.completed).count }
    var endedEarly: Int { total - completed }
    /// Sessioni concluse con una risposta (con "fai meno domande" alcune restano senza).
    var answered: Int { records.filter { $0.completed && $0.touchedPhone != nil }.count }
    var clean: Int { records.filter { $0.completed && $0.touchedPhone == false }.count }
    var touched: Int { records.filter { $0.completed && $0.touchedPhone == true }.count }
    /// Quota di sessioni con risposta in cui il telefono non è stato toccato.
    var cleanRate: Double? { answered > 0 ? Double(clean) / Double(answered) : nil }

    // MARK: Qualità del focus (stelle)

    /// Media delle stelle, come percentuale: 5 stelle = 100%.
    var quality: Double? { Stats.quality(records) }
    var rated: Int { records.compactMap(\.quality).count }

    static func quality(_ r: [SessionRecord]) -> Double? {
        let q = r.compactMap(\.quality)
        return q.isEmpty ? nil : Double(q.reduce(0, +)) / Double(q.count * 5)
    }

    // MARK: Focus

    var focusTotal: Int { records.reduce(0) { $0 + $1.focusedMinutes } }
    var focusToday: Int { focus(since: cal.startOfDay(for: now)) }
    var focusWeek: Int { focus(since: cal.date(byAdding: .day, value: -7, to: now) ?? .distantPast) }
    var focusMonth: Int { focus(since: cal.date(byAdding: .day, value: -30, to: now) ?? .distantPast) }
    var averageSession: Int? { total > 0 ? focusTotal / total : nil }
    var longestSession: Int? { records.map(\.focusedMinutes).max() }

    private func focus(since date: Date) -> Int {
        records.filter { $0.start >= date }.reduce(0) { $0 + $1.focusedMinutes }
    }

    /// Giorni con almeno una sessione, negli ultimi 30. Un conteggio, non una serie da difendere.
    var activeDays30: Int {
        let from = cal.date(byAdding: .day, value: -30, to: now) ?? .distantPast
        return Set(records.filter { $0.start >= from }.map { cal.startOfDay(for: $0.start) }).count
    }

    /// Minuti di focus per giorno, ultimi 7 giorni, dal più vecchio a oggi.
    var last7: [(day: Date, minutes: Int)] {
        let today = cal.startOfDay(for: now)
        return (0..<7).reversed().map { back in
            let day = cal.date(byAdding: .day, value: -back, to: today) ?? today
            let next = cal.date(byAdding: .day, value: 1, to: day) ?? day
            let m = records.filter { $0.start >= day && $0.start < next }.reduce(0) { $0 + $1.focusedMinutes }
            return (day, m)
        }
    }

    // MARK: Questa settimana contro la precedente (finestre di 7 giorni)

    struct Window {
        var focus: Int
        var sessions: Int
        var answered: Int
        var clean: Int
        var quality: Double?
        var medianDelay: Double?
        var cleanRate: Double? { answered > 0 ? Double(clean) / Double(answered) : nil }
    }

    private func window(daysAgo from: Int, to: Int) -> Window {
        let a = cal.date(byAdding: .day, value: -from, to: now) ?? .distantPast
        let b = cal.date(byAdding: .day, value: -to, to: now) ?? now
        let r = records.filter { $0.start >= a && $0.start < b }
        let done = r.filter { $0.completed && $0.touchedPhone != nil }
        let d = r.compactMap(\.startDelay).sorted()
        return Window(focus: r.reduce(0) { $0 + $1.focusedMinutes }, sessions: r.count,
                      answered: done.count, clean: done.filter { $0.touchedPhone == false }.count,
                      quality: Stats.quality(r), medianDelay: d.isEmpty ? nil : d[d.count / 2])
    }

    var thisWeek: Window { window(daysAgo: 7, to: -1) }
    var previousWeek: Window { window(daysAgo: 14, to: 7) }
    /// C'è qualcosa con cui confrontare.
    var hasComparison: Bool { previousWeek.sessions > 0 }

    /// Una frase sulla settimana, al posto di altri numeri. Dice la cosa più notevole, con gentilezza.
    var weekSentence: String? {
        let w = thisWeek, p = previousWeek
        guard w.sessions > 0 else {
            return p.sessions > 0 ? tr("Una settimana senza sessioni. Succede: il sasso è lì quando vuoi.",
                                      "A week without sessions. It happens: the stone is there when you want it.") : nil
        }
        guard hasComparison else {
            return tr("La prima settimana: \(w.sessions) sessioni e \(Fmt.minutes(w.focus)) di focus.",
                      "Your first week: \(w.sessions) sessions and \(Fmt.minutes(w.focus)) of focus.")
        }
        var good: [String] = []
        if let a = w.cleanRate, let b = p.cleanRate, a - b >= 0.1 {
            good.append(tr("Hai lasciato stare il telefono più spesso", "You left your phone alone more often"))
        }
        if let a = w.quality, let b = p.quality, a - b >= 0.1 {
            good.append(tr("il focus ti è sembrato migliore", "your focus felt better"))
        }
        if let a = w.medianDelay, let b = p.medianDelay, a < b * 0.8, b - a >= 15 {
            good.append(tr("hai iniziato più in fretta", "you started faster"))
        }
        if p.focus > 0, Double(w.focus) >= Double(p.focus) * 1.15 {
            good.append(tr("hai fatto \(Fmt.minutes(w.focus - p.focus)) di focus in più",
                           "you focused \(Fmt.minutes(w.focus - p.focus)) more"))
        }
        if !good.isEmpty {
            let list = good.prefix(2).joined(separator: tr(" e ", " and "))
            return list.prefix(1).uppercased() + list.dropFirst() + tr(" rispetto alla settimana prima.", " than the week before.")
        }
        if let a = w.cleanRate, let b = p.cleanRate, b - a >= 0.1 {
            return tr("Il telefono è tornato un po' più della settimana prima. Vale la pena notarlo, niente di più.",
                      "The phone came back a little more than the week before. Worth noticing, nothing more.")
        }
        if Double(w.focus) <= Double(p.focus) * 0.7 {
            return tr("Una settimana più leggera della precedente. Va bene anche così.",
                      "A lighter week than the one before. That's fine too.")
        }
        return tr("Una settimana simile alla precedente. La costanza conta.",
                  "A week much like the one before. Steady counts.")
    }

    // MARK: Per modalità

    struct ModeRow: Identifiable {
        var mode: Mode
        var count: Int
        var clean: Int
        var quality: Double?
        var id: String { mode.rawValue }
    }

    var perMode: [ModeRow] {
        Mode.allCases.map { m in
            let r = records.filter { $0.mode == m && $0.completed }
            return ModeRow(mode: m, count: r.filter { $0.touchedPhone != nil }.count,
                           clean: r.filter { $0.touchedPhone == false }.count, quality: Stats.quality(r))
        }
    }

    // MARK: Pause

    /// Pause fatte su quelle proposte. nil se non ne è mai stata proposta una.
    var breaks: (taken: Int, offered: Int)? {
        let o = records.compactMap(\.tookBreak)
        return o.isEmpty ? nil : (o.filter { $0 }.count, o.count)
    }

    // MARK: Fascia oraria

    /// Fascia con più minuti di focus (mattina 5–12, pomeriggio 12–18, sera 18–24, notte 0–5).
    var bestBand: String? {
        var minutes: [String: Int] = [:]
        for r in records {
            let h = cal.component(.hour, from: r.start)
            let band = h < 5 ? tr("Notte", "Night") : h < 12 ? tr("Mattina", "Morning")
                : h < 18 ? tr("Pomeriggio", "Afternoon") : tr("Sera", "Evening")
            minutes[band, default: 0] += r.focusedMinutes
        }
        guard let best = minutes.max(by: { $0.value < $1.value }), best.value > 0 else { return nil }
        return best.key
    }

    // MARK: Inizio

    private var delays: [Double] { records.compactMap(\.startDelay) }
    var medianStartDelay: Double? {
        let s = delays.sorted()
        guard !s.isEmpty else { return nil }
        return s.count % 2 == 1 ? s[s.count / 2] : (s[s.count / 2 - 1] + s[s.count / 2]) / 2
    }
    var bestStartDelay: Double? { delays.min() }
    /// Obiettivo del brief: sedersi e iniziare in meno di 2 minuti.
    var startedUnderTwoMinutes: (count: Int, of: Int)? {
        delays.isEmpty ? nil : (delays.filter { $0 < 120 }.count, delays.count)
    }

    // MARK: Distrazioni (solo se il rilevamento è attivo)

    var averageSwitches: Double? {
        let s = records.compactMap(\.appSwitches)
        return s.isEmpty ? nil : Double(s.reduce(0, +)) / Double(s.count)
    }
    /// Cambi di app nelle sessioni senza telefono, per confronto con le altre.
    var switchesWhenClean: Double? { average(clean: true) }
    var switchesWhenTouched: Double? { average(clean: false) }
    private func average(clean: Bool) -> Double? {
        let s = records.filter { $0.completed && $0.touchedPhone == !clean }.compactMap(\.appSwitches)
        return s.isEmpty ? nil : Double(s.reduce(0, +)) / Double(s.count)
    }
}

enum Fmt {
    static func minutes(_ m: Int) -> String {
        m >= 60 ? "\(m / 60) h \(m % 60) min" : "\(m) min"
    }
    static func seconds(_ s: Double) -> String {
        let n = Int(s.rounded())
        return n >= 60 ? "\(n / 60) min \(n % 60) s" : "\(n) s"
    }
    static func percent(_ x: Double) -> String { "\(Int((x * 100).rounded()))%" }
    static func decimal(_ x: Double) -> String {
        let s = String(format: "%.1f", x)
        return Lang.current == .it ? s.replacingOccurrences(of: ".", with: ",") : s
    }
    /// Variazione con segno: "+12 min", "−5%".
    static func delta(_ d: Int, unit: String) -> String {
        d == 0 ? "=" : (d > 0 ? "+" : "−") + "\(abs(d))\(unit)"
    }
    static func deltaMinutes(_ d: Int) -> String {
        d == 0 ? "=" : (d > 0 ? "+" : "−") + minutes(abs(d))
    }
    /// Conto alla rovescia "mm:ss" (o "h:mm:ss").
    static func clock(_ seconds: TimeInterval) -> String {
        let n = max(0, Int(seconds.rounded(.up)))
        let h = n / 3600, m = (n % 3600) / 60, s = n % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%02d:%02d", m, s)
    }
    static func time(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: Lang.current == .it ? "it_IT" : "en_US")
        f.timeStyle = .short
        return f.string(from: d)
    }
}
