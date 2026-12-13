import SwiftUI

@main
struct KoboDoApp: App {
    @StateObject private var store = Store()
    @StateObject private var themes = ThemeStore()

    var body: some Scene {
        MenuBarExtra {
            RootView()
                .environmentObject(store)
                .environmentObject(themes)
                .frame(width: 320, height: 520)
        } label: {
            // Icona statica e identica in ogni fase: niente numeri né movimento nella barra dei menu.
            Image(systemName: "circle")
        }
        .menuBarExtraStyle(.window)
    }
}
