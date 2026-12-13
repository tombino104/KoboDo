import AppKit
import Foundation

@MainActor
final class Store: ObservableObject {
    @Published private(set) var phase: Phase = .idle
    @Published private(set) var records: [SessionRecord] = []
    /// Avanza lentamente (ogni 10 s): guardarlo non deve dare nulla.
    @Published private(set) var progress: Double = 0
    // Stato della UI (niente @State: i macro SwiftUI richiedono Xcode completo)
    @Published var showStats = false
    @Published var holding = false
    @Published var soundEnabled: Bool {
        didSet { UserDefaults.standard.set(soundEnabled, forKey: "soundEnabled") }
    }

    private var timer: Timer?
    private let fileURL: URL

    init() {
        soundEnabled = UserDefaults.standard.bool(forKey: "soundEnabled")
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("KoboDo", isDirectory: true)
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        fileURL = base.appendingPathComponent("sessions.json")
        load()
    }

    // MARK: - Sessione

    func start(_ mode: Mode) {
        let now = Date()
        let end = now.addingTimeInterval(TimeInterval(mode.minutes * 60))
        phase = .running(start: now, end: end, mode: mode)
        progress = 0
        timer?.invalidate()
        let t = Timer(timeInterval: 10, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    /// Chiusura anticipata: gesto deliberato, nessuna punizione.
    func endEarly() {
        guard case let .running(start, _, mode) = phase else { return }
        stopTimer()
        let minutes = max(0, Int(Date().timeIntervalSince(start) / 60))
        append(SessionRecord(start: start, mode: mode, focusedMinutes: minutes, completed: false, touchedPhone: nil))
        phase = .idle
    }

    func answer(touchedPhone: Bool) {
        guard case let .awaitingAnswer(start, mode) = phase else { return }
        append(SessionRecord(start: start, mode: mode, focusedMinutes: mode.minutes, completed: true, touchedPhone: touchedPhone))
        phase = .idle
    }

    private func tick() {
        guard case let .running(start, end, mode) = phase else { return }
        let now = Date()
        if now >= end {
            stopTimer()
            progress = 1
            phase = .awaitingAnswer(start: start, mode: mode)
            if soundEnabled { NSSound(named: "Tink")?.play() }
        } else {
            progress = now.timeIntervalSince(start) / end.timeIntervalSince(start)
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    // MARK: - Statistiche (solo cose realmente misurate)

    var cleanSessions: Int {
        records.filter { $0.completed && $0.touchedPhone == false }.count
    }

    var completedSessions: Int { records.filter(\.completed).count }

    var totalFocusMinutes: Int { records.reduce(0) { $0 + $1.focusedMinutes } }

    var weekFocusMinutes: Int {
        let from = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? .distantPast
        return records.filter { $0.start >= from }.reduce(0) { $0 + $1.focusedMinutes }
    }

    /// Il giardino cresce con i minuti accumulati e non scende mai.
    var gardenLevel: Int { totalFocusMinutes / 60 }

    // MARK: - Persistenza

    private func append(_ record: SessionRecord) {
        records.append(record)
        save()
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        records = (try? decoder.decode([SessionRecord].self, from: data)) ?? []
    }

    private func save() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? encoder.encode(records) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }
}
