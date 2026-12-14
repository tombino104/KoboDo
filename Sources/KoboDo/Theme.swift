import SwiftUI

/// Un tema è interamente descritto da `themes.json`: colori, vetro, carattere dei titoli.
/// Nessun colore dell'interfaccia vive nel codice, tranne il tema di emergenza qui sotto.
struct Theme: Codable, Identifiable, Equatable {
    struct Colors: Codable, Equatable {
        var paperTop, paperBottom, ink, quiet, hairline, sunken, accent: String
    }
    struct Session: Codable, Equatable {
        var paper, ink, quiet: String
        /// Dal più scuro (in alto) al più chiaro (in basso).
        var field: [String]
    }
    struct Glass: Codable, Equatable {
        var fill, stroke, highlight, selected: String
        /// Opacità della carta quando la finestra è di vetro (0...1). Più basso, più si vede dietro.
        var window: Double?
    }

    var id: String
    var name: String
    /// Nomi tradotti, per codice lingua ("en"). Se manca, si usa `name`.
    var names: [String: String]?
    var appearance: String
    var display: String?
    var colors: Colors
    var session: Session
    var glass: Glass

    var isDark: Bool { appearance == "dark" }
    var displayName: String { names?[Lang.current.rawValue] ?? name }
    var windowOpacity: Double { glass.window ?? 0.72 }
    var ink: Color { Color(hex: colors.ink) }
    var quiet: Color { Color(hex: colors.quiet) }
    var hairline: Color { Color(hex: colors.hairline) }
    var sunken: Color { Color(hex: colors.sunken) }
    var accent: Color { Color(hex: colors.accent) }
    var paper: LinearGradient {
        LinearGradient(colors: [Color(hex: colors.paperTop), Color(hex: colors.paperBottom)],
                       startPoint: .top, endPoint: .bottom)
    }

    var fontDesign: Font.Design {
        switch display {
        case "rounded": return .rounded
        case "default": return .default
        default: return .serif
        }
    }

    func displayFont(_ size: CGFloat) -> Font {
        .system(size: size, weight: .regular, design: fontDesign)
    }

    /// Solo se `themes.json` manca o è illeggibile: un tema neutro per non lasciare l'app vuota.
    static let emergency = Theme(
        id: "emergenza", name: "Neutro", names: ["en": "Neutral"], appearance: "light", display: "default",
        colors: .init(paperTop: "#F5F5F5", paperBottom: "#E0E0E0", ink: "#202020", quiet: "#5A5A5A",
                      hairline: "#20202020", sunken: "#E6E6E6", accent: "#4F6B4A"),
        session: .init(paper: "#262626", ink: "#E8E8E8", quiet: "#A0A0A0",
                       field: ["#2A2A2A", "#333333", "#444444", "#555555", "#666666"]),
        glass: .init(fill: "#FFFFFF38", stroke: "#FFFFFFB8", highlight: "#FFFFFFE6", selected: "#FFFFFFD1")
    )
}

/// Un tema "virtuale" che segue l'aspetto di macOS: sceglie un tema chiaro o uno scuro.
struct SystemRule: Codable, Equatable {
    var id, name, light, dark: String
    var names: [String: String]?
    var displayName: String { names?[Lang.current.rawValue] ?? name }
}

struct ThemeFile: Codable {
    var version: Int
    var defaultTheme: String
    var system: SystemRule?
    var themes: [Theme]
}

@MainActor
final class ThemeStore: ObservableObject {
    @Published private(set) var themes: [Theme] = [Theme.emergency]
    @Published var selectedID: String {
        didSet { Prefs.d.set(selectedID, forKey: "themeID") }
    }
    @Published private(set) var system: SystemRule?
    /// Errore di lettura di un themes.json: si mostra nelle impostazioni invece di tacere.
    @Published private(set) var loadError: String?
    private var defaultID = Theme.emergency.id
    private var appearanceObserver: NSObjectProtocol?

    /// File dei temi dell'utente (opzionale): stessi campi, stessi id sostituiscono quelli di serie.
    static var userFileURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("KoboDo", isDirectory: true)
            .appendingPathComponent("themes.json")
    }

    init() {
        selectedID = Prefs.d.string(forKey: "themeID") ?? ""
        reload()
        // Il tema "Sistema" segue chiaro/scuro di macOS.
        appearanceObserver = DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name("AppleInterfaceThemeChangedNotification"), object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 150_000_000)
                self?.objectWillChange.send()
            }
        }
    }

    /// Il tema "Sistema" è quello scelto (o quello di default se non si è scelto nulla).
    var isSystemSelected: Bool {
        guard let s = system else { return false }
        return selectedID == s.id || (selectedID.isEmpty && defaultID == s.id)
    }

    /// Id da mostrare spuntato nell'elenco.
    var checkedID: String { isSystemSelected ? (system?.id ?? "") : current.id }

    var current: Theme {
        if let s = system, isSystemSelected {
            let dark = NSApp?.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            if let t = themes.first(where: { $0.id == (dark ? s.dark : s.light) }) { return t }
        }
        return themes.first { $0.id == selectedID }
            ?? themes.first { $0.id == defaultID }
            ?? themes.first
            ?? Theme.emergency
    }

    func reload() {
        var loaded: [Theme] = []
        var fallback = Theme.emergency.id
        var rule: SystemRule?
        var errors: [String] = []
        let decoder = JSONDecoder()
        if let url = Bundle.main.url(forResource: "themes", withExtension: "json") {
            do {
                let file = try decoder.decode(ThemeFile.self, from: Data(contentsOf: url))
                loaded = file.themes
                fallback = file.defaultTheme
                rule = file.system
            } catch {
                errors.append(tr("Temi di serie", "Built-in themes") + ": " + Self.describe(error))
            }
        }
        if FileManager.default.fileExists(atPath: Self.userFileURL.path) {
            do {
                let file = try decoder.decode(ThemeFile.self, from: Data(contentsOf: Self.userFileURL))
                if let r = file.system { rule = r }
                for t in file.themes {
                    if let i = loaded.firstIndex(where: { $0.id == t.id }) { loaded[i] = t } else { loaded.append(t) }
                }
            } catch {
                errors.append(tr("Il tuo themes.json", "Your themes.json") + ": " + Self.describe(error))
            }
        }
        themes = loaded.isEmpty ? [Theme.emergency] : loaded
        defaultID = fallback
        system = rule
        loadError = errors.isEmpty ? nil : errors.joined(separator: "\n")
    }

    /// Un messaggio leggibile: dove si trova l'errore nel file e che cosa non va.
    static func describe(_ error: Error) -> String {
        func path(_ c: [CodingKey]) -> String {
            c.map { $0.intValue.map { "[\($0)]" } ?? $0.stringValue }.joined(separator: ".")
        }
        switch error {
        case DecodingError.keyNotFound(let key, let ctx):
            let p = path(ctx.codingPath)
            return tr("manca \"\(key.stringValue)\"", "missing \"\(key.stringValue)\"") + (p.isEmpty ? "" : " (\(p))")
        case DecodingError.typeMismatch(_, let ctx), DecodingError.valueNotFound(_, let ctx):
            return tr("valore sbagliato in ", "wrong value at ") + path(ctx.codingPath)
        case DecodingError.dataCorrupted(let ctx):
            return ctx.codingPath.isEmpty ? tr("il JSON non è valido", "the JSON is not valid")
                : tr("valore non valido in ", "invalid value at ") + path(ctx.codingPath)
        default:
            return error.localizedDescription
        }
    }
}

extension Color {
    /// "#RRGGBB" oppure "#RRGGBBAA".
    init(hex: String) {
        var s = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        if s.count == 6 { s += "FF" }
        var v: UInt64 = 0
        Scanner(string: s).scanHexInt64(&v)
        self.init(.sRGB,
                  red: Double((v >> 24) & 0xFF) / 255,
                  green: Double((v >> 16) & 0xFF) / 255,
                  blue: Double((v >> 8) & 0xFF) / 255,
                  opacity: Double(v & 0xFF) / 255)
    }
}

/// Vetro sui controlli: Liquid Glass su macOS 26+, materiale altrove. Un bordo di luce lo rende leggibile
/// anche su fondi scuri e uniformi.
struct GlassControl<S: InsettableShape>: ViewModifier {
    let shape: S
    let theme: Theme
    var interactive = true

    func body(content: Content) -> some View {
        let rim = shape.strokeBorder(
            LinearGradient(colors: [Color(hex: theme.glass.highlight), Color(hex: theme.glass.stroke).opacity(0.25)],
                           startPoint: .top, endPoint: .bottom),
            lineWidth: 1)
            .allowsHitTesting(false)
        if Snapshot.active {
            // ImageRenderer non disegna il vetro: qui lo si imita con riempimento, luce e ombra.
            content
                .background(shape.fill(LinearGradient(colors: [Color.white.opacity(theme.isDark ? 0.16 : 0.55),
                                                               Color.white.opacity(theme.isDark ? 0.06 : 0.22)],
                                                      startPoint: .top, endPoint: .bottom)))
                .background(shape.fill(Color.black.opacity(theme.isDark ? 0.25 : 0.06)).blur(radius: 6).offset(y: 3))
                .overlay(rim)
        } else if #available(macOS 26.0, *) {
            let g = Glass.regular.tint(Color(hex: theme.glass.fill))
            content
                .glassEffect(interactive ? g.interactive() : g, in: shape)
                .overlay(rim)
        } else {
            content
                .background(shape.fill(.ultraThinMaterial))
                .background(shape.fill(Color(hex: theme.glass.fill)))
                .overlay(rim)
        }
    }
}

extension View {
    func glass<S: InsettableShape>(_ shape: S, theme: Theme, interactive: Bool = true) -> some View {
        modifier(GlassControl(shape: shape, theme: theme, interactive: interactive))
    }
}

/// Sfondo del pannello: carta sfumata con macchie di colore sfocate e ferme. Con la finestra di vetro
/// la carta è un po' trasparente e lascia passare il desktop, rifratto dal vetro.
struct Backdrop: View {
    let theme: Theme
    let session: Bool
    let glass: Bool

    var body: some View {
        let dark = theme.isDark
        ZStack {
            Rectangle().fill(theme.paper)
            Circle().fill(theme.accent.opacity(dark ? 0.34 : 0.36)).frame(width: 240, height: 240)
                .blur(radius: 50).offset(x: -110, y: -180)
            Circle().fill(Color(hex: theme.colors.paperBottom).opacity(dark ? 0.9 : 1)).frame(width: 260, height: 260)
                .blur(radius: 50).offset(x: 120, y: 200)
            Circle().fill(Color.white.opacity(dark ? 0.07 : 0.55)).frame(width: 150, height: 150)
                .blur(radius: 36).offset(x: 70, y: -40)
            ZStack {
                Rectangle().fill(Color(hex: theme.session.paper))
                Circle().fill(Color(hex: theme.session.field.last ?? "#555555").opacity(0.5))
                    .frame(width: 260, height: 260).blur(radius: 60).offset(x: -100, y: -200)
            }
            .opacity(session ? 1 : 0)
        }
        // Durante la sessione la carta è più piena: il conto alla rovescia deve restare leggibile.
        .opacity(glass ? (session ? max(theme.windowOpacity, 0.9) : theme.windowOpacity) : 1)
        .clipped()
        .ignoresSafeArea()
    }
}

/// Pressione con una piccola molla: il gesto si sente senza muovere nulla da solo.
struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.65), value: configuration.isPressed)
    }
}
