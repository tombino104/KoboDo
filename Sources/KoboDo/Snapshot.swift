import AppKit
import SwiftUI

/// Solo per sviluppo: `KoboDo --snapshot <cartella>` salva le schermate principali come PNG ed esce.
/// Il vetro vero non compare (ImageRenderer non lo disegna): serve a controllare impaginazione e testi.
@MainActor
enum Snapshot {
    nonisolated(unsafe) static var active = false
    static func runIfRequested() -> Bool {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "--snapshot"), i + 1 < args.count else { return false }
        active = true
        let dir = URL(fileURLWithPath: args[i + 1], isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let themes = ThemeStore()
        for theme in ["carta", "notte"] {
            themes.selectedID = theme
            for (name, screen) in [("home", Screen.home), ("stats", .stats), ("settings", .settings)] {
                let store = Store()
                store.screen = screen
                render(store, themes, dir.appendingPathComponent("\(theme)-\(name).png"))
            }
            for ind in Indicator.allCases {
                let store = Store()
                store.indicator = ind
                store.debugRun()
                render(store, themes, dir.appendingPathComponent("\(theme)-run-\(ind.rawValue).png"))
            }
        }
        return true
    }

    private static func render(_ store: Store, _ themes: ThemeStore, _ url: URL) {
        let view = RootView().environmentObject(store).environmentObject(themes)
        let r = ImageRenderer(content: view)
        r.scale = 2
        guard let img = r.nsImage, let tiff = img.tiffRepresentation,
              let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) else { return }
        try? png.write(to: url)
    }
}
