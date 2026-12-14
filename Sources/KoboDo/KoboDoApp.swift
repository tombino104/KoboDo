import AppKit

/// Avvio a mano con AppKit: icona e pannello sono nostri (vedi Panel.swift), niente MenuBarExtra.
@main
enum KoboDoMain {
    @MainActor static let delegate = AppDelegate()

    @MainActor static func main() {
        let app = NSApplication.shared
        if Snapshot.runIfRequested() { return }
        app.setActivationPolicy(.accessory)
        app.delegate = delegate
        app.run()
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var store: Store!
    private var themes: ThemeStore!
    private var panel: PanelController!

    func applicationDidFinishLaunching(_ notification: Notification) {
        store = Store()
        themes = ThemeStore()
        panel = PanelController(store: store, themes: themes)
        // Al primo avvio il pannello si apre da solo, per la domanda di benvenuto.
        if store.screen == .welcome {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in self?.panel.open() }
        }
    }
}
