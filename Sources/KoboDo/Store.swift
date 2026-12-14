import AppKit
import Foundation
import ServiceManagement
import UniformTypeIdentifiers

/// Preferenza booleana salvata in UserDefaults, con un valore di default.
private func pref(_ key: String, _ def: Bool) -> Bool {
    UserDefaults.standard.object(forKey: key) as? Bool ?? def
}

@MainActor
final class Store: ObservableObject {
    @Published private(set) var phase: Phase = .idle
    @Published private(set) var records: [SessionRecord] = []
    @Published private(set) var progress: Double = 0
    // Stato della UI (niente @State: i macro SwiftUI richiedono Xcode completo)
    @Published var screen: Screen = UserDefaults.standard.bool(forKey: "onboarded") ? .home : .welcome
    @Published var mode: Mode = Mode(rawValue: UserDefaults.standard.string(forKey: "mode") ?? "") ?? .breve {
        didSet { UserDefaults.standard.set(mode.rawValue, forKey: "mode") }
    }
    @Published private(set) var remainingMinutes: Int?
    @Published var launchAtLogin = false
    @Published var launchNote: String?
    @Published var confirmErase = false
    @Published var dataNote: String?
    @Published private(set) var updateMessage: String?
    @Published private(set) var updateURL: URL?
    @Published var drag: CGSize = .zero
    @Published var holding = false
    @Published var holdProgress: Double = 0
    /// Il pannello è aperto: serve all'icona nella barra dei menu.
    @Published var panelOpen = false

    // MARK: Impostazioni

    @Published var language: Lang = Lang.stored {
        didSet { UserDefaults.standard.set(language.rawValue, forKey: "language") }
    }
    @Published var indicator: Indicator = Indicator(rawValue: UserDefaults.standard.string(forKey: "indicator") ?? "") ?? .ring {
        didSet { UserDefaults.standard.set(indicator.rawValue, forKey: "indicator") }
    }
    /// Finestra di vetro: la carta lascia passare un po' di quello che c'è dietro.
    @Published var glassWindow = pref("glassWindow", true) {
        didSet { UserDefaults.standard.set(glassWindow, forKey: "glassWindow") }
    }
    @Published var showTimeInBar = pref("showTimeInBar", false) {
        didSet { UserDefaults.standard.set(showTimeInBar, forKey: "showTimeInBar") }
    }
    @Published var soundEnabled = pref("soundEnabled", false) {
        didSet { UserDefaults.standard.set(soundEnabled, forKey: "soundEnabled") }
    }
    @Published var haptics = pref("haptics", true) {
        didSet { UserDefaults.standard.set(haptics, forKey: "haptics") }
    }
    /// Opzionale, spento di default, tutto in locale: conta i cambi di app durante la sessione.
    @Published var trackSwitches = pref("trackSwitches", false) {
        didSet { UserDefaults.standard.set(trackSwitches, forKey: "trackSwitches") }
    }
    // Concentrazione tramite Comandi Rapidi
    @Published var focusEnabled = pref("focusEnabled", false) {
        didSet { UserDefaults.standard.set(focusEnabled, forKey: "focusEnabled"); if focusEnabled { loadShortcuts() } }
    }
    @Published var focusStart = UserDefaults.standard.string(forKey: "focusStart") ?? "" {
        didSet { UserDefaults.standard.set(focusStart, forKey: "focusStart") }
    }
    @Published var focusEnd = UserDefaults.standard.string(forKey: "focusEnd") ?? "" {
        didSet { UserDefaults.standard.set(focusEnd, forKey: "focusEnd") }
    }
    @Published private(set) var shortcutNames: [String] = []
    // Scorciatoia globale
    @Published var hotkeyEnabled = pref("hotkeyEnabled", false) {
        didSet { UserDefaults.standard.set(hotkeyEnabled, forKey: "hotkeyEnabled"); applyHotkey() }
    }
    @Published private(set) var hotkeyCode: UInt32 = UInt32(UserDefaults.standard.object(forKey: "hotkeyCode") as? Int ?? 40) // K
    @Published private(set) var hotkeyMods: UInt32 = UInt32(UserDefaults.standard.object(forKey: "hotkeyMods") as? Int ?? 2304) // ⌥⌘
    @Published private(set) var hotkeyKey: String = UserDefaults.standard.string(forKey: "hotkeyKey") ?? "K"
    @Published var recordingHotkey = false {
        didSet { recordingHotkey ? startRecording() : stopRecording() }
    }

    var hotkeyLabel: String { Hotkey.symbols(hotkeyMods) + hotkeyKey }

    private var tickTimer: Timer?
    private var endTimer: Timer?
    private var openedAt: Date?
    private var pendingDelay: Double?
    private var pendingSwitches: Int?
    private var switchCount = 0
    private var switchObserver: NSObjectProtocol?
    private var wakeObserver: NSObjectProtocol?
    private var recorder: Any?
    /// Il sasso è già entrato nella zona della conca (per un solo tocco di haptic).
    var nearBasin = false
    private let fileURL: URL
    private let activeURL: URL

    init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("KoboDo", isDirectory: true)
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        fileURL = base.appendingPathComponent("sessions.json")
        activeURL = base.appendingPathComponent("active.json")
        launchAtLogin = SMAppService.mainApp.status == .enabled
        load()
        restoreActive()
        applyHotkey()
        if focusEnabled { loadShortcuts() }
        // Dopo lo stop il Mac può aver superato la fine: si ricontrolla subito.
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
    }

    /// Chiamato dal pannello quando si apre.
    func panelOpened() {
        panelOpen = true
        confirmErase = false
        dataNote = nil
        tick()
        guard phase == .idle else { return }
        // Tempo per iniziare: dall'apertura del pannello all'inizio della sessione.
        openedAt = Date()
        if screen != .welcome { screen = .home }
    }

    func panelClosed() {
        panelOpen = false
        recordingHotkey = false
        drag = .zero
        nearBasin = false
    }

    // MARK: - Aggiornamenti (solo quando lo chiedi tu)

    func checkForUpdates() {
        if let url = updateURL { NSWorkspace.shared.open(url); return }
        updateMessage = tr("Controllo…", "Checking…")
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
                    updateMessage = tr("Scarica \(latest)", "Download \(latest)")
                } else {
                    updateMessage = tr("Sei aggiornato", "Up to date")
                }
            } catch {
                updateMessage = tr("Controllo non riuscito", "Check failed")
            }
        }
    }

    // MARK: - Avvio all'accesso e primo avvio

    func setLaunchAtLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            launchNote = SMAppService.mainApp.status == .requiresApproval
                ? tr("Approvalo in Impostazioni di Sistema, Elementi di login.",
                     "Approve it in System Settings, Login Items.") : nil
        } catch {
            launchNote = tr("Non riuscito. Sposta KoboDo in Applicazioni e riprova.",
                            "Failed. Move KoboDo to Applications and try again.")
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
        openedAt = nil
        let end = now.addingTimeInterval(TimeInterval(mode.minutes * 60))
        phase = .running(start: now, end: end, mode: mode)
        progress = 0
        remainingMinutes = mode.minutes
        startSwitchCounting(from: 0)
        schedule(end: end)
        saveActive()
        if focusEnabled { Shortcuts.run(focusStart) }
    }

    /// Solo per le istantanee: una sessione a metà, senza timer né file.
    func debugRun() {
        let now = Date()
        phase = .running(start: now.addingTimeInterval(-11 * 60), end: now.addingTimeInterval(14 * 60), mode: .breve)
    }

    /// Chiusura anticipata: gesto deliberato, nessuna punizione.
    func endEarly() {
        guard case let .running(start, _, mode) = phase else { return }
        stopTimers()
        let minutes = max(0, Int(Date().timeIntervalSince(start) / 60))
        append(SessionRecord(start: start, mode: mode, focusedMinutes: minutes, completed: false,
                             touchedPhone: nil, startDelay: pendingDelay, appSwitches: finishSwitchCounting()))
        phase = .idle
        screen = .home
        clearActive()
        if focusEnabled { Shortcuts.run(focusEnd) }
    }

    func answer(touchedPhone: Bool) {
        guard case let .awaitingAnswer(start, mode) = phase else { return }
        append(SessionRecord(start: start, mode: mode, focusedMinutes: mode.minutes, completed: true,
                             touchedPhone: touchedPhone, startDelay: pendingDelay, appSwitches: pendingSwitches))
        pendingSwitches = nil
        phase = .idle
        screen = .home
        clearActive()
    }

    /// Due timer: uno lento per l'avanzamento, uno esatto per la fine.
    private func schedule(end: Date) {
        tickTimer?.invalidate()
        endTimer?.invalidate()
        let t = Timer(timeInterval: 5, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        RunLoop.main.add(t, forMode: .common)
        tickTimer = t
        let e = Timer(fire: end, interval: 0, repeats: false) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        RunLoop.main.add(e, forMode: .common)
        endTimer = e
    }

    private func tick() {
        guard case let .running(start, end, mode) = phase else { return }
        let now = Date()
        if now >= end {
            stopTimers()
            progress = 1
            pendingSwitches = finishSwitchCounting()
            phase = .awaitingAnswer(start: start, mode: mode)
            saveActive()
            if soundEnabled { NSSound(named: "Tink")?.play() }
            if focusEnabled { Shortcuts.run(focusEnd) }
        } else {
            progress = now.timeIntervalSince(start) / end.timeIntervalSince(start)
            let m = Int(ceil(end.timeIntervalSince(now) / 60))
            if m != remainingMinutes { remainingMinutes = m }
        }
    }

    private func stopTimers() {
        remainingMinutes = nil
        tickTimer?.invalidate(); tickTimer = nil
        endTimer?.invalidate(); endTimer = nil
    }

    // MARK: - Haptic (solo trackpad Force Touch; altrove non fa nulla)

    func haptic(_ p: NSHapticFeedbackManager.FeedbackPattern) {
        guard haptics else { return }
        NSHapticFeedbackManager.defaultPerformer.perform(p, performanceTime: .now)
    }

    // MARK: - Comandi Rapidi

    func loadShortcuts() {
        Task { shortcutNames = await Shortcuts.list() }
    }

    // MARK: - Scorciatoia globale

    private func applyHotkey() {
        if hotkeyEnabled { Hotkey.shared.register(keyCode: hotkeyCode, carbonModifiers: hotkeyMods) }
        else { Hotkey.shared.unregister() }
    }

    private func startRecording() {
        Hotkey.shared.unregister()
        recorder = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
            guard let self else { return e }
            if e.keyCode == 53 { self.recordingHotkey = false; return nil } // Esc: annulla
            let mods = Hotkey.carbonModifiers(e.modifierFlags)
            // Serve almeno un modificatore tra ⌘ ⌥ ⌃, altrimenti si ruberebbe un tasto normale.
            guard mods & ~UInt32(512) != 0 else { NSSound.beep(); return nil }
            self.hotkeyCode = UInt32(e.keyCode)
            self.hotkeyMods = mods
            self.hotkeyKey = (e.charactersIgnoringModifiers ?? "?").uppercased()
            UserDefaults.standard.set(Int(self.hotkeyCode), forKey: "hotkeyCode")
            UserDefaults.standard.set(Int(self.hotkeyMods), forKey: "hotkeyMods")
            UserDefaults.standard.set(self.hotkeyKey, forKey: "hotkeyKey")
            self.recordingHotkey = false
            return nil
        }
    }

    private func stopRecording() {
        if let r = recorder { NSEvent.removeMonitor(r) }
        recorder = nil
        applyHotkey()
    }

    // MARK: - Cambi di app (opzionale)

    private func startSwitchCounting(from n: Int) {
        switchCount = n
        guard trackSwitches else { return }
        let me = Bundle.main.bundleIdentifier
        switchObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            guard app?.bundleIdentifier != me else { return }
            Task { @MainActor in
                guard let self else { return }
                self.switchCount += 1
                self.saveActive()
            }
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

    // MARK: - Sessione attiva su disco

    private func saveActive() {
        let a: ActiveSession
        switch phase {
        case .idle: clearActive(); return
        case let .running(start, end, mode):
            a = ActiveSession(start: start, end: end, mode: mode, awaitingAnswer: false,
                              startDelay: pendingDelay, appSwitches: switchObserver != nil ? switchCount : nil)
        case let .awaitingAnswer(start, mode):
            a = ActiveSession(start: start, end: start.addingTimeInterval(TimeInterval(mode.minutes * 60)),
                              mode: mode, awaitingAnswer: true, startDelay: pendingDelay, appSwitches: pendingSwitches)
        }
        if let data = try? Self.encoder.encode(a) { try? data.write(to: activeURL, options: .atomic) }
    }

    private func clearActive() {
        try? FileManager.default.removeItem(at: activeURL)
    }

    /// Al riavvio: la sessione riprende da dove era. Se nel frattempo è finita, arriva la domanda.
    private func restoreActive() {
        guard let data = try? Data(contentsOf: activeURL),
              let a = try? Self.decoder.decode(ActiveSession.self, from: data) else { return }
        pendingDelay = a.startDelay
        if a.awaitingAnswer || Date() >= a.end {
            pendingSwitches = a.appSwitches
            phase = .awaitingAnswer(start: a.start, mode: a.mode)
            progress = 1
            saveActive()
        } else {
            phase = .running(start: a.start, end: a.end, mode: a.mode)
            if a.appSwitches != nil || trackSwitches { startSwitchCounting(from: a.appSwitches ?? 0) }
            schedule(end: a.end)
            tick()
        }
    }

    // MARK: - Esportazione e backup

    /// CSV con una riga per sessione: si apre in Numbers o Excel.
    func exportCSV() {
        var lines = ["start,mode,planned_minutes,focused_minutes,completed,touched_phone,start_delay_seconds,app_switches"]
        let iso = ISO8601DateFormatter()
        for r in records.sorted(by: { $0.start < $1.start }) {
            let touched = r.touchedPhone.map { $0 ? "yes" : "no" } ?? ""
            let delay = r.startDelay.map { String(Int($0.rounded())) } ?? ""
            let sw = r.appSwitches.map(String.init) ?? ""
            lines.append("\(iso.string(from: r.start)),\(r.mode.rawValue),\(r.mode.minutes),\(r.focusedMinutes),\(r.completed ? "yes" : "no"),\(touched),\(delay),\(sw)")
        }
        let data = Data((lines.joined(separator: "\n") + "\n").utf8)
        savePanel(name: "KoboDo-\(Self.day()).csv", type: .commaSeparatedText, data: data,
                  note: tr("CSV esportato.", "CSV exported."))
    }

    func exportBackup() {
        guard let data = try? Self.encoder.encode(records) else { return }
        savePanel(name: "KoboDo-backup-\(Self.day()).json", type: .json, data: data,
                  note: tr("Backup salvato.", "Backup saved."))
    }

    /// Ripristino: unisce il backup ai dati attuali, senza duplicare le sessioni.
    func importBackup() {
        PanelController.shared?.close()
        NSApp.activate(ignoringOtherApps: true)
        let p = NSOpenPanel()
        p.allowedContentTypes = [.json]
        p.allowsMultipleSelection = false
        guard p.runModal() == .OK, let url = p.url else { return }
        guard let data = try? Data(contentsOf: url),
              let incoming = try? Self.decoder.decode([SessionRecord].self, from: data) else {
            dataNote = tr("File non valido: non è un backup di KoboDo.", "Invalid file: not a KoboDo backup.")
            return
        }
        let known = Set(records.map(\.id))
        let added = incoming.filter { !known.contains($0.id) }
        records.append(contentsOf: added)
        records.sort { $0.start < $1.start }
        save()
        dataNote = tr("Aggiunte \(added.count) sessioni.", "Added \(added.count) sessions.")
    }

    private func savePanel(name: String, type: UTType, data: Data, note: String) {
        PanelController.shared?.close()
        NSApp.activate(ignoringOtherApps: true)
        let p = NSSavePanel()
        p.nameFieldStringValue = name
        p.allowedContentTypes = [type]
        guard p.runModal() == .OK, let url = p.url else { return }
        do { try data.write(to: url, options: .atomic); dataNote = note }
        catch { dataNote = tr("Salvataggio non riuscito.", "Could not save.") }
    }

    private static func day() -> String {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; return f.string(from: Date())
    }

    // MARK: - Persistenza

    private static var encoder: JSONEncoder {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return e
    }
    private static var decoder: JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }

    private func append(_ record: SessionRecord) {
        records.append(record)
        save()
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        records = (try? Self.decoder.decode([SessionRecord].self, from: data)) ?? []
    }

    private func save() {
        if let data = try? Self.encoder.encode(records) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }

    var dataFolder: URL { fileURL.deletingLastPathComponent() }
}
