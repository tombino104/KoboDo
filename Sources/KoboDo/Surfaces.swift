import AppKit
import SwiftUI

/// Superficie circolare che traduce il mouse in uno spostamento (in punti, y verso il basso).
struct DragSurface: NSViewRepresentable {
    var onChange: (CGSize) -> Void
    var onEnd: (CGSize) -> Void

    func makeNSView(context: Context) -> DragNSView {
        let v = DragNSView()
        v.onChange = onChange; v.onEnd = onEnd
        return v
    }
    func updateNSView(_ v: DragNSView, context: Context) {
        v.onChange = onChange; v.onEnd = onEnd
    }
}

final class DragNSView: NSView {
    var onChange: (CGSize) -> Void = { _ in }
    var onEnd: (CGSize) -> Void = { _ in }
    private var origin: NSPoint = .zero

    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func hitTest(_ point: NSPoint) -> NSView? {
        let p = convert(point, from: superview)
        let c = NSPoint(x: bounds.midX, y: bounds.midY)
        return hypot(p.x - c.x, p.y - c.y) <= bounds.width / 2 ? self : nil
    }
    override func mouseDown(with event: NSEvent) { origin = event.locationInWindow }
    override func mouseDragged(with event: NSEvent) { onChange(delta(event)) }
    override func mouseUp(with event: NSEvent) { onEnd(delta(event)) }

    private func delta(_ e: NSEvent) -> CGSize {
        CGSize(width: e.locationInWindow.x - origin.x, height: -(e.locationInWindow.y - origin.y))
    }
}


/// Superficie circolare che misura da quanto tempo il mouse resta premuto.
struct HoldSurface: NSViewRepresentable {
    var duration: Double
    var onProgress: (Double) -> Void
    var onComplete: () -> Void

    func makeNSView(context: Context) -> HoldNSView { let v = HoldNSView(); update(v); return v }
    func updateNSView(_ v: HoldNSView, context: Context) { update(v) }
    private func update(_ v: HoldNSView) {
        v.duration = duration; v.onProgress = onProgress; v.onComplete = onComplete
    }
}

final class HoldNSView: NSView {
    var duration = 2.0
    var onProgress: (Double) -> Void = { _ in }
    var onComplete: () -> Void = { }
    private var timer: Timer?
    private var t0 = Date()

    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? {
        let p = convert(point, from: superview)
        return hypot(p.x - bounds.midX, p.y - bounds.midY) <= bounds.width / 2 ? self : nil
    }

    override func mouseDown(with event: NSEvent) {
        t0 = Date()
        timer?.invalidate()
        let tm = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] _ in
            guard let self else { return }
            let p = min(1, Date().timeIntervalSince(self.t0) / self.duration)
            self.onProgress(p)
            if p >= 1 { self.stop(); self.onComplete() }
        }
        RunLoop.main.add(tm, forMode: .common)
        timer = tm
    }
    override func mouseUp(with event: NSEvent) { stop(); onProgress(0) }

    private func stop() { timer?.invalidate(); timer = nil }
    deinit { timer?.invalidate() }
}


extension View {
    /// Le superfici AppKit non si disegnano nelle istantanee: lì si sostituiscono con uno spazio vuoto.
    @ViewBuilder func liveOnly() -> some View {
        if Snapshot.active { Color.clear } else { self }
    }
}
