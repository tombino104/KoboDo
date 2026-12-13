// Genera lo sfondo del DMG (600x400, @2x): scripts/make-dmg-background.swift <output.png>
import AppKit

let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "dmg-background.png"
let size = NSSize(width: 600, height: 400)
let scale: CGFloat = 2

let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale),
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
rep.size = size

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

// Sfondo caldo e tranquillo
NSColor(calibratedRed: 0.96, green: 0.95, blue: 0.92, alpha: 1).setFill()
NSRect(origin: .zero, size: size).fill()

let ink = NSColor(calibratedWhite: 0.25, alpha: 1)
let soft = NSColor(calibratedWhite: 0.5, alpha: 1)

func draw(_ text: String, y: CGFloat, size fs: CGFloat, color: NSColor, weight: NSFont.Weight) {
    let p = NSMutableParagraphStyle(); p.alignment = .center
    let attrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: fs, weight: weight), .foregroundColor: color, .paragraphStyle: p]
    text.draw(in: NSRect(x: 0, y: y, width: size.width, height: fs + 8), withAttributes: attrs)
}

draw("KoboDo", y: 335, size: 26, color: ink, weight: .semibold)
draw("Trascina l'app nella cartella Applicazioni", y: 305, size: 13, color: soft, weight: .regular)

// Freccia tra le due icone (icone a x=150 e x=450, y centro ~ 170 da sotto)
let arrow = NSBezierPath()
arrow.lineWidth = 3
arrow.lineCapStyle = .round
arrow.lineJoinStyle = .round
arrow.move(to: NSPoint(x: 240, y: 190))
arrow.line(to: NSPoint(x: 360, y: 190))
arrow.move(to: NSPoint(x: 340, y: 208))
arrow.line(to: NSPoint(x: 360, y: 190))
arrow.line(to: NSPoint(x: 340, y: 172))
soft.setStroke()
arrow.stroke()

NSGraphicsContext.restoreGraphicsState()
try rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
