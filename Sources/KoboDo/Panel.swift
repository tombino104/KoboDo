import AppKit
import Combine
import SwiftUI

enum PanelMetrics {
    static let size = CGSize(width: 320, height: 540)
    static let radius: CGFloat = 26
}

/// Pannello senza bordi, nostro: nessuno sfondo di sistema sotto, quindi gli angoli sono esattamente i nostri.
final class KoboPanel: NSPanel {
    var onEscape: () -> Void = {}
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
    override func cancelOperation(_ sender: Any?) { onEscape() }
}

/// Icona e pannello nella barra dei menu, al posto di MenuBarExtra.
@MainActor
final class PanelController: NSObject, NSWindowDelegate {
    static var shared: PanelController?

    private let store: Store
    private let themes: ThemeStore
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let panel: KoboPanel
    private var label: NSHostingView<StatusLabel>!
    private var clickMonitor: Any?
    private var bag = Set<AnyCancellable>()

    init(store: Store, themes: ThemeStore) {
        self.store = store
        self.themes = themes
        panel = KoboPanel(contentRect: CGRect(origin: .zero, size: PanelMetrics.size),
                          styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        super.init()
        Self.shared = self
        setUpPanel()
        setUpItem()
        Hotkey.shared.action = { [weak self] in self?.toggle() }
    }

    // MARK: Icona

    private func setUpItem() {
        guard let button = item.button else { return }
        button.target = self
        button.action = #selector(clicked)
        button.sendAction(on: [.leftMouseDown, .rightMouseDown])
        let host = PassThroughHost(rootView: StatusLabel(store: store))
        host.translatesAutoresizingMaskIntoConstraints = false
        button.addSubview(host)
        NSLayoutConstraint.activate([
            host.centerYAnchor.constraint(equalTo: button.centerYAnchor),
            host.leadingAnchor.constraint(equalTo: button.leadingAnchor, constant: 6),
        ])
        label = host
        button.setAccessibilityLabel("KoboDo")
        resizeItem()
        // La larghezza segue i minuti, se mostrati.
        store.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in DispatchQueue.main.async { self?.resizeItem() } }
            .store(in: &bag)
    }

    private func resizeItem() {
        let w = label.fittingSize.width
        item.length = ceil(w) + 12
    }

    @objc private func clicked() { toggle() }

    // MARK: Pannello

    private func setUpPanel() {
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        panel.isMovable = false
        panel.hidesOnDeactivate = false
        panel.animationBehavior = .utilityWindow
        panel.delegate = self
        panel.onEscape = { [weak self] in self?.close() }

        let frame = CGRect(origin: .zero, size: PanelMetrics.size)
        let host = NSHostingView(rootView: RootView().environmentObject(store).environmentObject(themes))
        host.frame = frame
        host.autoresizingMask = [.width, .height]

        // Contenitore con angoli continui: taglia vetro e contenuto con la stessa forma.
        let container = NSView(frame: frame)
        container.wantsLayer = true
        container.layer?.cornerRadius = PanelMetrics.radius
        container.layer?.cornerCurve = .continuous
        container.layer?.masksToBounds = true

        if #available(macOS 26.0, *) {
            let glass = NSGlassEffectView(frame: frame)
            glass.cornerRadius = PanelMetrics.radius
            glass.style = .regular
            glass.autoresizingMask = [.width, .height]
            glass.contentView = host
            container.addSubview(glass)
        } else {
            let fx = NSVisualEffectView(frame: frame)
            fx.material = .popover
            fx.blendingMode = .behindWindow
            fx.state = .active
            fx.autoresizingMask = [.width, .height]
            container.addSubview(fx)
            container.addSubview(host)
        }
        panel.contentView = container
    }

    func toggle() {
        panel.isVisible ? close() : open()
    }

    /// A fine sessione o pausa: il pannello compare senza prendere la tastiera, così non interrompe
    /// quello che stai scrivendo. Un clic altrove lo chiude.
    func present() {
        guard !panel.isVisible else { return }
        open(takeKey: false)
    }

    func open(takeKey: Bool = true) {
        position()
        store.panelOpened()
        panel.alphaValue = 0
        if takeKey { panel.makeKeyAndOrderFront(nil) } else { panel.orderFrontRegardless() }
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.18
            panel.animator().alphaValue = 1
        }
        item.button?.highlight(true)
        // Un clic fuori chiude il pannello, come un menu.
        clickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor in self?.close() }
        }
    }

    func close() {
        guard panel.isVisible else { return }
        if let m = clickMonitor { NSEvent.removeMonitor(m) }
        clickMonitor = nil
        item.button?.highlight(false)
        store.panelClosed()
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.14
            panel.animator().alphaValue = 0
        }, completionHandler: { [weak self] in
            Task { @MainActor in
                guard let self, self.panel.alphaValue == 0 else { return }
                self.panel.orderOut(nil)
            }
        })
    }

    /// Sotto l'icona, centrato, senza uscire dallo schermo.
    private func position() {
        guard let button = item.button, let bw = button.window else { return }
        let b = bw.convertToScreen(button.convert(button.bounds, to: nil))
        let screen = bw.screen ?? NSScreen.main
        let visible = screen?.visibleFrame ?? .zero
        var x = b.midX - PanelMetrics.size.width / 2
        x = min(max(x, visible.minX + 8), visible.maxX - PanelMetrics.size.width - 8)
        let y = b.minY - 6 - PanelMetrics.size.height
        panel.setFrame(CGRect(x: x, y: y, width: PanelMetrics.size.width, height: PanelMetrics.size.height), display: true)
    }

    nonisolated func windowDidResignKey(_ notification: Notification) {
        Task { @MainActor in
            // Durante la registrazione della scorciatoia o un pannello di salvataggio resta tutto com'è.
            if !self.store.recordingHotkey { self.close() }
        }
    }
}

/// Vista ospitata nel pulsante della barra: non deve rubare i clic al pulsante.
final class PassThroughHost<V: View>: NSHostingView<V> {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

// MARK: - Icona nella barra dei menu

/// Il sasso e la conca, disegnati a mano: fuori dalla conca a riposo, dentro durante la sessione,
/// dentro con un segno quando la sessione è finita e aspetta la risposta.
struct StatusLabel: View {
    @ObservedObject var store: Store

    var body: some View {
        HStack(spacing: 4) {
            Image(nsImage: StatusIcon.image(state))
                .renderingMode(.template)
            if store.showTimeInBar, let m = store.remainingMinutes {
                Text(String(format: "%d:00", m))
                    .font(.system(size: 13, weight: .medium))
                    .monospacedDigit()
                    .contentTransition(.numericText(countsDown: true))
            }
        }
        .foregroundStyle(.primary)
        .fixedSize()
        .animation(.smooth(duration: 0.6), value: store.remainingMinutes)
        .animation(.smooth(duration: 0.4), value: state)
    }

    private var state: StatusIcon.State {
        switch store.phase {
        case .idle: return .idle
        case .running: return .running
        case .awaitingAnswer, .breakOffer: return .done
        case .resting: return .resting
        }
    }
}

enum StatusIcon {
    enum State: Hashable { case idle, running, done, resting }

    private static var cache: [State: NSImage] = [:]

    static func image(_ s: State) -> NSImage {
        if let i = cache[s] { return i }
        let size = NSSize(width: 18, height: 18)
        let img = NSImage(size: size, flipped: false) { _ in
            NSColor.black.setStroke()
            NSColor.black.setFill()
            // La conca: un arco aperto in alto.
            let bowl = NSBezierPath()
            bowl.appendArc(withCenter: NSPoint(x: 9, y: 9), radius: 7, startAngle: 200, endAngle: 340, clockwise: false)
            bowl.lineWidth = 1.6
            bowl.lineCapStyle = .round
            bowl.stroke()
            switch s {
            case .idle:
                // Il sasso aspetta, sopra la conca.
                let stone = NSBezierPath(ovalIn: NSRect(x: 6.2, y: 10.6, width: 5.6, height: 5.6))
                stone.lineWidth = 1.4
                stone.stroke()
            case .running:
                // Il sasso è posato.
                NSBezierPath(ovalIn: NSRect(x: 5.8, y: 3.6, width: 6.4, height: 6.4)).fill()
            case .resting:
                // Pausa: il sasso è fuori dalla conca, accanto, a riposare.
                let stone = NSBezierPath(ovalIn: NSRect(x: 6.2, y: 10.6, width: 5.6, height: 5.6))
                stone.fill()
            case .done:
                NSBezierPath(ovalIn: NSRect(x: 5.8, y: 3.6, width: 6.4, height: 6.4)).fill()
                // Un punto in alto: c'è una domanda che ti aspetta.
                NSBezierPath(ovalIn: NSRect(x: 7.4, y: 13.2, width: 3.2, height: 3.2)).fill()
            }
            return true
        }
        img.isTemplate = true
        cache[s] = img
        return img
    }
}
