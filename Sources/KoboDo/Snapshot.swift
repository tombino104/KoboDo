import AppKit
import SwiftUI

/// Solo per sviluppo: `KoboDo --snapshot <cartella>` crea le immagini del README ed esce.
/// Usa dati di esempio e un dominio di preferenze a parte: i dati e le impostazioni veri non si toccano.
/// ImageRenderer non disegna il vetro né i controlli AppKit, quindi qui sono imitati.
@MainActor
enum Snapshot {
    nonisolated(unsafe) static var active = false

    static func runIfRequested() -> Bool {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "--snapshot"), i + 1 < args.count else { return false }
        active = true
        let suite = "org.kobodo.snapshot"
        UserDefaults().removePersistentDomain(forName: suite)
        Prefs.d = UserDefaults(suiteName: suite) ?? .standard
        Prefs.d.set(true, forKey: "onboarded")
        Prefs.d.set(true, forKey: "showTimeInBar")
        let dir = URL(fileURLWithPath: args[i + 1], isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        for lang in [Lang.en, .it] {
            Prefs.d.set(lang.rawValue, forKey: "language")
            let sfx = lang == .en ? "" : ".it"
            save(Hero(), dir.appendingPathComponent("hero\(sfx).png"))
            save(Trio(title: nil, panels: [
                .init(theme: "carta", setup: { $0.indicator = .ring; $0.demo(phase: running()) }),
                .init(theme: "carta", setup: { $0.indicator = .fill; $0.demo(phase: running()) }),
                .init(theme: "carta", setup: { $0.indicator = .bar; $0.demo(phase: running()) }),
            ]), dir.appendingPathComponent("indicators\(sfx).png"))
            save(Trio(title: nil, panels: [
                .init(theme: "salvia", setup: { $0.demo(phase: .awaitingAnswer(start: Date(), mode: .medio)) }),
                .init(theme: "salvia", setup: { $0.demo(phase: .awaitingAnswer(start: Date(), mode: .medio)); $0.answer(touchedPhone: false) }),
                .init(theme: "salvia", setup: { $0.demo(phase: .breakOffer(mode: .medio, record: UUID())) }),
            ]), dir.appendingPathComponent("ending\(sfx).png"))
            save(Trio(title: nil, panels: [
                .init(theme: "carta", setup: { $0.screen = .welcome }),
                .init(theme: "salvia", setup: { $0.screen = .home; $0.demoMilestone = .light }),
                .init(theme: "notte", setup: { $0.screen = .home; $0.demoMilestone = .free }),
            ]), dir.appendingPathComponent("path\(sfx).png"))
            save(Trio(title: nil, panels: [
                .init(theme: "carta", setup: { $0.screen = .home }),
                .init(theme: "salvia", setup: { $0.screen = .home }),
                .init(theme: "notte", setup: { $0.screen = .home }),
            ]), dir.appendingPathComponent("themes\(sfx).png"))
            save(Trio(title: nil, panels: [
                .init(theme: "notte", setup: { $0.screen = .stats }),
                .init(theme: "carta", setup: { $0.screen = .settings }),
            ]), dir.appendingPathComponent("stats-settings\(sfx).png"))
            save(SocialCard(), dir.appendingPathComponent("og\(sfx).png"))
            save(MenuBarStrip(), dir.appendingPathComponent("menubar\(sfx).png"))
        }
        UserDefaults().removePersistentDomain(forName: suite)
        return true
    }

    // MARK: Dati di esempio

    static func running() -> Phase {
        let now = Date()
        return .running(start: now.addingTimeInterval(-31 * 60), end: now.addingTimeInterval(21 * 60 + 14), mode: .medio)
    }

    static func resting() -> Phase {
        let now = Date()
        return .resting(start: now.addingTimeInterval(-6 * 60), end: now.addingTimeInterval(11 * 60 + 40), record: UUID())
    }

    /// Tre settimane plausibili, sempre uguali (niente casualità vera).
    static let demoRecords: [SessionRecord] = {
        var out: [SessionRecord] = []
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        var seed: UInt64 = 7
        func next(_ n: Int) -> Int { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return Int((seed >> 33) % UInt64(n)) }
        for back in (0..<21).reversed() {
            let day = cal.date(byAdding: .day, value: -back, to: today)!
            let count = back < 7 ? [2, 3, 2, 1, 3, 2, 2][back] : [1, 2, 0, 2, 1, 3, 1][back % 7]
            for k in 0..<count {
                let mode: Mode = [.breve, .medio, .medio, .lungo][next(4)]
                let hour = [9, 11, 15, 17, 21][min(4, k * 2 + next(2))]
                let start = cal.date(bySettingHour: hour, minute: next(50), second: 0, of: day)!
                if start > Date() { continue }
                let early = next(9) == 0
                let touched = back < 7 ? next(6) == 0 : next(3) == 0
                out.append(SessionRecord(start: start, mode: mode,
                                         focusedMinutes: early ? mode.minutes / 2 : mode.minutes,
                                         completed: !early, touchedPhone: early ? nil : touched,
                                         startDelay: Double(30 + next(200)), appSwitches: 2 + next(9),
                                         tookBreak: early ? nil : next(4) != 0,
                                         quality: early ? nil : (touched ? 2 + next(2) : 3 + next(3))))
            }
        }
        return out
    }()

    // MARK: Composizione

    struct PanelSpec {
        var theme: String
        var setup: (Store) -> Void
    }

    static func panel(_ spec: PanelSpec) -> some View {
        let store = Store()
        store.demo(records: demoRecords)
        spec.setup(store)
        let themes = ThemeStore()
        themes.selectedID = spec.theme
        return ShotPanel(store: store, themes: themes)
    }

    private static func save<V: View>(_ view: V, _ url: URL) {
        let r = ImageRenderer(content: view.environment(\.locale, Locale(identifier: Lang.current == .it ? "it_IT" : "en_US")))
        r.scale = 2
        guard let cg = r.cgImage else { return }
        let rep = NSBitmapImageRep(cgImage: cg)
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
    }
}

/// Uno sfondo da scrivania: verde profondo con luci calde, per dare al vetro qualcosa da mostrare.
struct Wallpaper: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: "#1D2A22"), Color(hex: "#34452F"), Color(hex: "#5B5A3C")],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            Circle().fill(Color(hex: "#C9A15E")).frame(width: 520).blur(radius: 140).offset(x: 380, y: 260).opacity(0.7)
            Circle().fill(Color(hex: "#7FA27A")).frame(width: 600).blur(radius: 160).offset(x: -420, y: -200).opacity(0.6)
            Circle().fill(Color(hex: "#2E4A5A")).frame(width: 500).blur(radius: 150).offset(x: 60, y: -320).opacity(0.7)
        }
    }
}

/// Un pannello come appare sul Mac: sfondo sfocato dietro (il "vetro"), contenuto, ombra.
struct ShotPanel: View {
    @ObservedObject var store: Store
    @ObservedObject var themes: ThemeStore

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: PanelMetrics.radius, style: .continuous)
        ZStack {
            Wallpaper().frame(width: 900, height: 900).blur(radius: 30).saturation(1.3)
                .frame(width: PanelMetrics.size.width, height: PanelMetrics.size.height).clipped()
            RootView().environmentObject(store).environmentObject(themes)
        }
        .frame(width: PanelMetrics.size.width, height: PanelMetrics.size.height)
        .clipShape(shape)
        .shadow(color: .black.opacity(0.45), radius: 34, y: 18)
    }
}

/// Barra dei menu finta, con l'icona di KoboDo e i minuti.
struct FakeMenuBar: View {
    var state: StatusIcon.State
    var minutes: Int?
    var width: CGFloat

    var body: some View {
        HStack(spacing: 18) {
            Spacer()
            Image(systemName: "wifi")
            Image(systemName: "battery.75percent")
            HStack(spacing: 4) {
                Image(nsImage: StatusIcon.image(state)).renderingMode(.template)
                if let m = minutes { Text("\(m):00").monospacedDigit() }
            }
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(Capsule().fill(Color.white.opacity(0.18)))
            Text(Lang.current == .it ? "Lun 14 dic  10:24" : "Mon Dec 14  10:24")
        }
        .font(.system(size: 13, weight: .medium))
        .foregroundStyle(.white)
        .padding(.horizontal, 18)
        .frame(width: width, height: 30)
        .background(Color.black.opacity(0.28))
    }
}

/// Immagine principale: la barra dei menu e tre momenti dell'app.
struct Hero: View {
    var body: some View {
        let w: CGFloat = 1240
        ZStack(alignment: .top) {
            Wallpaper()
            FakeMenuBar(state: .running, minutes: 22, width: w)
            HStack(alignment: .top, spacing: 44) {
                Snapshot.panel(.init(theme: "carta", setup: { $0.screen = .home }))
                Snapshot.panel(.init(theme: "carta", setup: { $0.indicator = .ring; $0.demo(phase: Snapshot.running()) }))
                Snapshot.panel(.init(theme: "notte", setup: { $0.screen = .stats }))
            }
            .padding(.top, 74)
        }
        .frame(width: w, height: 700)
        .clipped()
    }
}

/// Due o tre pannelli affiancati sullo sfondo.
struct Trio: View {
    var title: String?
    var panels: [Snapshot.PanelSpec]

    var body: some View {
        let w = CGFloat(panels.count) * PanelMetrics.size.width + CGFloat(panels.count - 1) * 44 + 140
        ZStack {
            Wallpaper()
            HStack(alignment: .top, spacing: 44) {
                ForEach(0..<panels.count, id: \.self) { i in Snapshot.panel(panels[i]) }
            }
        }
        .frame(width: w, height: PanelMetrics.size.height + 120)
        .clipped()
    }
}

/// Gli stati dell'icona nella barra dei menu, su barra chiara e scura.
struct MenuBarStrip: View {
    var body: some View {
        let items: [(StatusIcon.State, String, Int?)] = [
            (.idle, tr("Pronta", "Ready"), nil),
            (.running, tr("In sessione", "In a session"), 22),
            (.done, tr("Finita: c'è una domanda", "Done: a question waits"), nil),
            (.resting, tr("In pausa", "On a break"), 11),
        ]
        VStack(spacing: 0) {
            ForEach([false, true], id: \.self) { dark in
                HStack(spacing: 0) {
                    ForEach(0..<items.count, id: \.self) { i in
                        VStack(spacing: 10) {
                            HStack(spacing: 4) {
                                Image(nsImage: StatusIcon.image(items[i].0)).renderingMode(.template)
                                if let m = items[i].2 { Text("\(m):00").monospacedDigit() }
                            }
                            .font(.system(size: 13, weight: .medium))
                            .scaleEffect(1.6)
                            .frame(height: 40)
                            Text(items[i].1).font(.system(size: 12))
                                .opacity(0.7)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .foregroundStyle(dark ? Color.white : Color(hex: "#24211D"))
                .padding(.vertical, 22)
                .background(dark ? Color(hex: "#1F2420") : Color(hex: "#EFECE4"))
            }
        }
        .frame(width: 900)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(20)
    }
}

/// Anteprima per i link condivisi (1200×630): icona, nome, una frase, un pannello.
struct SocialCard: View {
    var body: some View {
        ZStack {
            Wallpaper()
            HStack(spacing: 56) {
                VStack(alignment: .leading, spacing: 18) {
                    if let url = Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
                       let icon = NSImage(contentsOf: url) {
                        Image(nsImage: icon).resizable().interpolation(.high).frame(width: 112, height: 112)
                    }
                    Text("KoboDo").font(.system(size: 64, weight: .regular, design: .serif)).foregroundStyle(.white)
                    Text(tr("Impara a staccarti dal telefono mentre studi.",
                            "Learn to put your phone down while you study."))
                        .font(.system(size: 30, weight: .regular, design: .serif))
                        .foregroundStyle(.white.opacity(0.9))
                        .fixedSize(horizontal: false, vertical: true)
                    Text(tr("Per Mac · Non blocca niente", "For Mac · Blocks nothing"))
                        .font(.system(size: 20, weight: .medium)).foregroundStyle(.white.opacity(0.65))
                }
                .frame(width: 560, alignment: .leading)
                Snapshot.panel(.init(theme: "carta", setup: { $0.indicator = .ring; $0.demo(phase: Snapshot.running()) }))
                    .scaleEffect(0.95)
                    .frame(height: 540)
                    .offset(y: 70)
            }
        }
        .frame(width: 1200, height: 630)
        .clipped()
    }
}
