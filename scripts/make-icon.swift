// Disegna l'icona di KoboDo: un sasso di vetro posato in una conca, su un fondo di muschio scuro.
// Uso: swift scripts/make-icon.swift out.png   (1024x1024)
import AppKit

let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon-1024.png"
let S: CGFloat = 1024

func rgb(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
func grad(_ colors: [CGColor], _ locs: [CGFloat]) -> CGGradient {
    CGGradient(colorsSpace: cs, colors: colors as CFArray, locations: locs)!
}

guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(S), pixelsHigh: Int(S), bitsPerSample: 8,
                                 samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                 bytesPerRow: 0, bitsPerPixel: 0),
      let gctx = NSGraphicsContext(bitmapImageRep: rep) else { fatalError("context") }
NSGraphicsContext.current = gctx
let c = gctx.cgContext

// Forma: quadrato arrotondato in stile macOS (824 su 1024), con ombra morbida.
let body = CGRect(x: 100, y: 100, width: 824, height: 824)
let shape = CGPath(roundedRect: body, cornerWidth: 188, cornerHeight: 188, transform: nil)
c.saveGState()
c.setShadow(offset: CGSize(width: 0, height: -14), blur: 34, color: rgb(0x000000, 0.45))
c.addPath(shape); c.setFillColor(rgb(0xD8D3C5)); c.fillPath()
c.restoreGState()

c.saveGState()
c.addPath(shape); c.clip()

// Fondo: muschio scuro che sale verso l'alto.
c.drawLinearGradient(grad([rgb(0xFAF8F2), rgb(0xE9E5D8), rgb(0xCFCABA)], [0, 0.55, 1]),
                     start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])
// Luce morbida in alto a sinistra.
c.drawRadialGradient(grad([rgb(0xFFFFFF, 0.55), rgb(0xFFFFFF, 0)], [0, 1]),
                     startCenter: CGPoint(x: 330, y: 820), startRadius: 0,
                     endCenter: CGPoint(x: 330, y: 820), endRadius: 560, options: [])

// Conca: un incavo scuro con bordo che cattura la luce in basso.
let basinC = CGPoint(x: 512, y: 500), basinR: CGFloat = 290
c.saveGState()
c.addEllipse(in: CGRect(x: basinC.x - basinR, y: basinC.y - basinR, width: basinR * 2, height: basinR * 2))
c.clip()
c.drawLinearGradient(grad([rgb(0xB9B4A4), rgb(0xE4E0D3)], [0, 1]),
                     start: CGPoint(x: 512, y: basinC.y + basinR), end: CGPoint(x: 512, y: basinC.y - basinR), options: [])
// Ombra interna dall'alto.
c.drawRadialGradient(grad([rgb(0x3A3528, 0), rgb(0x3A3528, 0.32)], [0.5, 1]),
                     startCenter: CGPoint(x: 512, y: basinC.y - 40), startRadius: 0,
                     endCenter: CGPoint(x: 512, y: basinC.y - 40), endRadius: basinR * 1.05, options: [])
c.restoreGState()
// Bordo: luce sul lato basso, buio sul lato alto.
c.saveGState()
c.setLineWidth(7)
c.addEllipse(in: CGRect(x: basinC.x - basinR, y: basinC.y - basinR, width: basinR * 2, height: basinR * 2))
c.replacePathWithStrokedPath(); c.clip()
c.drawLinearGradient(grad([rgb(0xFFFFFF, 0.95), rgb(0xFFFFFF, 0.1), rgb(0x3A3528, 0.35)], [0, 0.5, 1]),
                     start: CGPoint(x: 512, y: basinC.y - basinR), end: CGPoint(x: 512, y: basinC.y + basinR), options: [])
c.restoreGState()

// Sasso di vetro.
let st = CGPoint(x: 500, y: 452), sr: CGFloat = 188
let stoneRect = CGRect(x: st.x - sr, y: st.y - sr, width: sr * 2, height: sr * 2)
// Ombra del sasso nella conca.
c.saveGState()
c.setShadow(offset: CGSize(width: 0, height: -26), blur: 46, color: rgb(0x2A2418, 0.45))
c.setFillColor(rgb(0x4F6444)); c.fillEllipse(in: stoneRect)
c.restoreGState()

c.saveGState()
c.addEllipse(in: stoneRect); c.clip()
// Corpo: vetro verde salvia, più chiaro verso il basso (luce rifratta).
c.drawLinearGradient(grad([rgb(0x2F4426), rgb(0x5E7A4E), rgb(0xB5CD98)], [0, 0.55, 1]),
                     start: CGPoint(x: 512, y: st.y + sr), end: CGPoint(x: 512, y: st.y - sr), options: [])
// Alone interno scuro in alto a destra per dare volume.
c.drawRadialGradient(grad([rgb(0x12200E, 0), rgb(0x12200E, 0.5)], [0.4, 1]),
                     startCenter: CGPoint(x: 450, y: 560), startRadius: 0,
                     endCenter: CGPoint(x: 450, y: 560), endRadius: sr * 1.35, options: [])
// Caustica luminosa in basso.
c.drawRadialGradient(grad([rgb(0xFFFFE8, 0.85), rgb(0xFFFFE8, 0)], [0, 1]),
                     startCenter: CGPoint(x: 510, y: st.y - sr * 0.78), startRadius: 0,
                     endCenter: CGPoint(x: 510, y: st.y - sr * 0.78), endRadius: sr * 0.7, options: [])
// Riflesso ampio in alto a sinistra.
c.saveGState()
c.translateBy(x: 428, y: 566); c.rotate(by: .pi / 5)
c.addEllipse(in: CGRect(x: -88, y: -34, width: 176, height: 68)); c.clip()
c.drawLinearGradient(grad([rgb(0xFFFFFF, 0.8), rgb(0xFFFFFF, 0.05)], [0, 1]),
                     start: CGPoint(x: -88, y: 34), end: CGPoint(x: 88, y: -34), options: [])
c.restoreGState()
c.restoreGState()
// Bordo del vetro.
c.saveGState()
c.setLineWidth(5)
c.addEllipse(in: stoneRect.insetBy(dx: 2.5, dy: 2.5)); c.replacePathWithStrokedPath(); c.clip()
c.drawLinearGradient(grad([rgb(0xFFFFFF, 0.9), rgb(0xFFFFFF, 0.1), rgb(0xF4FFD8, 0.75)], [0, 0.55, 1]),
                     start: CGPoint(x: 400, y: st.y + sr), end: CGPoint(x: 600, y: st.y - sr), options: [])
c.restoreGState()
// Punto di luce.
c.setFillColor(rgb(0xFFFFFF, 0.95))
c.fillEllipse(in: CGRect(x: 396, y: 584, width: 24, height: 24))

c.restoreGState()
// Filo di luce sul bordo dell'icona.
c.saveGState()
c.setLineWidth(3)
c.addPath(shape); c.replacePathWithStrokedPath(); c.clip()
c.drawLinearGradient(grad([rgb(0xFFFFFF, 0.35), rgb(0xFFFFFF, 0)], [0, 0.4]),
                     start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])
c.restoreGState()

NSGraphicsContext.current = nil
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("OK \(out)")
