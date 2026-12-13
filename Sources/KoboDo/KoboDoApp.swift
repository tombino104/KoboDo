import SwiftUI

@main
struct KoboDoApp: App {
    @StateObject private var store = Store()

    var body: some Scene {
        MenuBarExtra {
            RootView()
                .environmentObject(store)
                .frame(width: 300)
        } label: {
            // Icona statica: niente numeri né movimento nella barra dei menu.
            Image(systemName: icon)
        }
        .menuBarExtraStyle(.window)
    }

    private var icon: String {
        switch store.phase {
        case .idle: return "circle"
        case .running: return "circle.dotted"
        case .awaitingAnswer: return "circle.fill"
        }
    }
}
