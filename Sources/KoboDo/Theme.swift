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
    }

    var id: String
    var name: String
    var appearance: String
    var display: String?
    var colors: Colors
    var session: Session
    var glass: Glass

    var isDark: Bool { appearance == "dark" }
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
        id: "emergenza", name: "Neutro", appearance: "light", display: "default",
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
        didSet { UserDefaults.standard.set(selectedID, forKey: "themeID") }
    }
    @Published private(set) var system: SystemRule?
    private var defaultID = Theme.emergency.id
    private var appearanceObserver: NSObjectProtocol?

    /// File dei temi dell'utente (opzionale): stessi campi, stessi id sostituiscono quelli di serie.
    static var userFileURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("KoboDo", isDirectory: true)
            .appendingPathComponent("themes.json")
    }

    init() {
        selectedID = UserDefaults.standard.string(forKey: "themeID") ?? ""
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
        let decoder = JSONDecoder()
        if let url = Bundle.main.url(forResource: "themes", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let file = try? decoder.decode(ThemeFile.self, from: data) {
            loaded = file.themes
            fallback = file.defaultTheme
            rule = file.system
        }
        if let data = try? Data(contentsOf: Self.userFileURL),
           let file = try? decoder.decode(ThemeFile.self, from: data) {
            if let r = file.system { rule = r }
            for t in file.themes {
                if let i = loaded.firstIndex(where: { $0.id == t.id }) { loaded[i] = t } else { loaded.append(t) }
            }
        }
        themes = loaded.isEmpty ? [Theme.emergency] : loaded
        defaultID = fallback
        system = rule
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

/// Il vetro vive solo sui controlli: segmenti, sasso, Sì/No, anello di chiusura.
struct GlassControl<S: Shape>: ViewModifier {
    let shape: S
    let theme: Theme
    var interactive = true

    func body(content: Content) -> some View {
        if #available(macOS 26.0, *) {
            if interactive { content.glassEffect(.regular.interactive(), in: shape) }
            else { content.glassEffect(.regular, in: shape) }
        } else {
            content
                .background(shape.fill(.ultraThinMaterial))
                .background(shape.fill(Color(hex: theme.glass.fill)))
                .overlay(shape.stroke(Color(hex: theme.glass.stroke), lineWidth: 1))
        }
    }
}

extension View {
    func glass<S: Shape>(_ shape: S, theme: Theme, interactive: Bool = true) -> some View {
        modifier(GlassControl(shape: shape, theme: theme, interactive: interactive))
    }
}

/// Sfondo del popover: carta con macchie di colore sfocate e ferme. Dà al vetro qualcosa da rifrangere.
struct Backdrop: View {
    let theme: Theme
    let session: Bool

    var body: some View {
        let dark = theme.isDark
        ZStack {
            Rectangle().fill(theme.paper)
            Circle().fill(theme.accent.opacity(dark ? 0.30 : 0.34)).frame(width: 220, height: 220)
                .blur(radius: 46).offset(x: -110, y: -170)
            Circle().fill(Color(hex: theme.colors.paperBottom).opacity(dark ? 0.9 : 1)).frame(width: 260, height: 260)
                .blur(radius: 50).offset(x: 120, y: 190)
            Circle().fill(Color.white.opacity(dark ? 0.07 : 0.55)).frame(width: 150, height: 150)
                .blur(radius: 36).offset(x: 70, y: -40)
            Rectangle().fill(Color(hex: theme.session.paper)).opacity(session ? 1 : 0)
        }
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

/// Rende trasparente la finestra del popover, così gli angoli arrotondati del contenuto sono quelli che si vedono.
struct WindowStyler: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView { let v = NSView(); apply(v); return v }
    func updateNSView(_ v: NSView, context: Context) { apply(v) }
    private func apply(_ v: NSView) {
        DispatchQueue.main.async {
            guard let w = v.window else { return }
            w.isOpaque = false
            w.backgroundColor = .clear
            w.hasShadow = true
            w.invalidateShadow()
        }
    }
}
