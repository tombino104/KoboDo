import AppKit
import Foundation
import ServiceManagement

@MainActor
final class Store: ObservableObject {
    @Published private(set) var phase: Phase = .idle
    @Published private(set) var records: [SessionRecord] = []
    /// Avanza lentamente (ogni 10 s): guardarlo non deve dare nulla.
    @Published private(set) var progress: Double = 0
    // Stato della UI (niente @State: i macro SwiftUI richiedono Xcode completo)
    @Published var screen: Screen = UserDefaults.standard.bool(forKey: "onboarded") ? .home : .welcome
    /// Modalità predefinita: si ricorda l'ultima scelta.
    @Published var mode: Mode = Mode(rawValue: UserDefaults.standard.string(forKey: "mode") ?? "") ?? .breve {
        didSet { UserDefaults.standard.set(mode.rawValue, forKey: "mode") }
    }
    /// Opzionale: minuti rimanenti accanto all'icona (i secondi restano fermi a :00).
    @Published var showTimeInBar: Bool = UserDefaults.standard.bool(forKey: "showTimeInBar") {
        didSet { UserDefaults.standard.set(showTimeInBar, forKey: "showTimeInBar") }
    }
    @Published private(set) var remainingMinutes: Int?
    @Published var launchAtLogin: Bool = false
    @Published var launchNote: String?
    @Published var confirmErase = false
    @Published private(set) var updateMessage: String?
    @Published private(set) var updateURL: URL?
    @Published var drag: CGSize = .zero
    @Published var holding = false
    @Published var holdProgress: Double = 0
    @Published var soundEnabled: Bool {
        didSet { UserDefaults.standard.set(soundEnabled, forKey: "soundEnabled") }
    }
    /// Opzionale, spento di default, tutto in locale: conta i cambi di app durante la sessione.
    @Published var trackSwitches: Bool {
        didSet { UserDefaults.standard.set(trackSwitches, forKey: "trackSwitches") }
    }

    private var timer: Timer?
    private var openedAt: Date?
    private var pendingDelay: Double?
    private var switchCount = 0
    private var switchObserver: NSObjectProtocol?
    private var keyObserver: NSObjectProtocol?
    private let fileURL: URL

    init() {
        soundEnabled = UserDefaults.standard.bool(forKey: "soundEnabled")
        trackSwitches = UserDefaults.standard.bool(forKey: "trackSwitches")
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("KoboDo", isDirectory: true)
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        fileURL = base.appendingPathComponent("sessions.json")
        launchAtLogin = SMAppService.mainApp.status == .enabled
        load()
        // Tempo di inizio: da quando il popover si apre a quando si preme "Inizia".
        keyObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didBecomeKeyNotification, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.phase == .idle else { return }
                self.openedAt = Date()
                if self.screen != .welcome { self.screen = .home }
                self.confirmErase = false
            }
        }
    }

    // MARK: - Aggiornamenti (solo quando lo chiedi tu)

    func checkForUpdates() {
        if let url = updateURL { NSWorkspace.shared.open(url); return }
        updateMessage = "Controllo…"
        Task {
            do {
                let url = URL(string: "https://api.github.com/repos/tombino104/KoboDo/releases/latest")!
                var req = URLRequest(url: url)
                req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
                let (data, _) = try await URLSession.shared.data(for: req)
                struct R: Decodable { var tag_name: String; var html_url: String }
                let r = try JSONDecoder().decode(R.self, from: data)
                let latest = r.tag_name.trimmingCharacters(in: CharacterSet(charactersIn: "vV"))
                if latest.compare(AppInfo.version, options: .numeric) == .orderedDescending {
                    updateURL = URL(string: r.html_url)
                    updateMessage = "Scarica \(latest)"
                } else {
                    updateMessage = "Sei aggiornato"
                }
            } catch {
                updateMessage = "Controllo non riuscito"
            }
        }
    }

    // MARK: - Avvio all'accesso e primo avvio

    func setLaunchAtLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            launchNote = SMAppService.mainApp.status == .requiresApproval
                ? "Approvalo in Impostazioni di Sistema, Elementi di login." : nil
        } catch {
            launchNote = "Non riuscito. Sposta KoboDo in Applicazioni e riprova."
        }
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }

    func finishWelcome(launchAtLogin on: Bool) {
        setLaunchAtLogin(on)
        UserDefaults.standard.set(true, forKey: "onboarded")
        screen = .home
    }

    func eraseAll() {
        records = []
        save()
        confirmErase = false
    }

    // MARK: - Sessione

    func start(_ mode: Mode) {
        guard phase == .idle else { return }
        let now = Date()
        if let o = openedAt {
            let d = now.timeIntervalSince(o)
            pendingDelay = d < 3600 ? d : nil
        } else {
            pendingDelay = nil
        }
        let end = now.addingTimeInterval(TimeInterval(mode.minutes * 60))
        phase = .running(start: now, end: end, mode: mode)
        progress = 0
        remainingMinutes = mode.minutes
        startSwitchCounting()
        timer?.invalidate()
        let t = Timer(timeInterval: 5, repeats: true) { [weak self] _ in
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
        append(SessionRecord(start: start, mode: mode, focusedMinutes: minutes, completed: false,
                             touchedPhone: nil, startDelay: pendingDelay, appSwitches: finishSwitchCounting()))
        phase = .idle
        screen = .home
    }

    func answer(touchedPhone: Bool) {
        guard case let .awaitingAnswer(start, mode) = phase else { return }
        append(SessionRecord(start: start, mode: mode, focusedMinutes: mode.minutes, completed: true,
                             touchedPhone: touchedPhone, startDelay: pendingDelay, appSwitches: pendingSwitches))
        pendingSwitches = nil
        phase = .idle
        screen = .home
    }

    private var pendingSwitches: Int?

    private func tick() {
        guard case let .running(start, end, mode) = phase else { return }
        let now = Date()
        if now >= end {
            stopTimer()
            progress = 1
            pendingSwitches = finishSwitchCounting()
            phase = .awaitingAnswer(start: start, mode: mode)
            if soundEnabled { NSSound(named: "Tink")?.play() }
        } else {
            progress = now.timeIntervalSince(start) / end.timeIntervalSince(start)
            let m = Int(ceil(end.timeIntervalSince(now) / 60))
            if m != remainingMinutes { remainingMinutes = m }
        }
    }

    private func stopTimer() {
        remainingMinutes = nil
        timer?.invalidate()
        timer = nil
    }

    // MARK: - Cambi di app (opzionale)

    private func startSwitchCounting() {
        switchCount = 0
        guard trackSwitches else { return }
        let me = Bundle.main.bundleIdentifier
        switchObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            guard app?.bundleIdentifier != me else { return }
            Task { @MainActor in self?.switchCount += 1 }
        }
    }

    /// Ferma il conteggio. nil se il rilevamento era spento: il dato non è stato misurato.
    private func finishSwitchCounting() -> Int? {
        guard let obs = switchObserver else { return nil }
        NSWorkspace.shared.notificationCenter.removeObserver(obs)
        switchObserver = nil
        return switchCount
    }

    // MARK: - Statistiche

    var stats: Stats { Stats(records: records) }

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

    var dataFolder: URL { fileURL.deletingLastPathComponent() }
}
