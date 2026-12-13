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
            // Di default l'icona è statica e identica in ogni fase. Solo se lo chiedi compaiono i minuti.
            HStack(spacing: 4) {
                Image(systemName: "circle")
                if store.showTimeInBar, let m = store.remainingMinutes {
                    Text(String(format: "%d:00", m))
                        .monospacedDigit()
                        .contentTransition(.numericText(countsDown: true))
                }
            }
            .animation(.smooth(duration: 0.6), value: store.remainingMinutes)
        }
        .menuBarExtraStyle(.window)
    }
}
