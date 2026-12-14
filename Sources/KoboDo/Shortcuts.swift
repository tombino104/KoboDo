import Foundation

/// macOS non offre un'API pubblica per la modalità Concentrazione. La via ufficiale sono i Comandi Rapidi:
/// l'utente crea un comando con l'azione "Imposta Concentrazione" e KoboDo lo esegue all'inizio e alla fine.
enum Shortcuts {
    private static let tool = "/usr/bin/shortcuts"

    static var available: Bool { FileManager.default.isExecutableFile(atPath: tool) }

    /// Nomi dei comandi rapidi dell'utente.
    static func list() async -> [String] {
        await Task.detached {
            guard available else { return [] }
            let p = Process()
            p.executableURL = URL(fileURLWithPath: tool)
            p.arguments = ["list"]
            let out = Pipe()
            p.standardOutput = out
            p.standardError = Pipe()
            do { try p.run() } catch { return [] }
            let data = out.fileHandleForReading.readDataToEndOfFile()
            p.waitUntilExit()
            return String(decoding: data, as: UTF8.self)
                .split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
                .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
        }.value
    }

    /// Esegue un comando rapido in background, senza aprire l'app Comandi Rapidi.
    static func run(_ name: String) {
        guard available, !name.isEmpty else { return }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: tool)
        p.arguments = ["run", name]
        p.standardOutput = Pipe()
        p.standardError = Pipe()
        try? p.run()
    }
}
