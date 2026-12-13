// Draws the ScrollKT app icon and writes a 1024x1024 PNG.
// Usage: swift scripts/make-icon.swift <output.png>
// Run scripts/make-icon.sh instead to produce AppIcon.icns and the asset catalog set.
import AppKit

let size: CGFloat = 1024
let output = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon_1024.png"

guard let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size),
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
) else { fatalError("could not create bitmap") }

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let ctx = NSGraphicsContext.current!.cgContext

// Background tile: macOS icon grid puts an 824pt rounded square inside the 1024 canvas.
let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
let tilePath = NSBezierPath(roundedRect: tile, xRadius: 185, yRadius: 185)

// Drop shadow under the tile.
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28,
              color: NSColor.black.withAlphaComponent(0.35).cgColor)
NSColor(calibratedRed: 0.20, green: 0.32, blue: 0.85, alpha: 1).setFill()
tilePath.fill()
ctx.restoreGState()

// Gradient fill: bright blue at the top to deep indigo at the bottom.
NSGradient(
    starting: NSColor(calibratedRed: 0.29, green: 0.62, blue: 1.00, alpha: 1),
    ending: NSColor(calibratedRed: 0.27, green: 0.18, blue: 0.78, alpha: 1)
)!.draw(in: tilePath, angle: -90)

// Mouse body.
let body = CGRect(x: 362, y: 230, width: 300, height: 470)
let bodyPath = NSBezierPath(roundedRect: body, xRadius: 150, yRadius: 150)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24,
              color: NSColor.black.withAlphaComponent(0.30).cgColor)
NSColor.white.setFill()
bodyPath.fill()
ctx.restoreGState()
NSGradient(
    starting: NSColor.white,
    ending: NSColor(calibratedWhite: 0.86, alpha: 1)
)!.draw(in: bodyPath, angle: -90)

// Button split line.
let split = NSBezierPath()
split.move(to: CGPoint(x: body.midX, y: body.maxY - 4))
split.line(to: CGPoint(x: body.midX, y: 520))
split.lineWidth = 8
NSColor(calibratedWhite: 0.72, alpha: 1).setStroke()
split.stroke()

// Scroll wheel.
let wheel = CGRect(x: body.midX - 26, y: 520, width: 52, height: 110)
NSColor(calibratedRed: 0.27, green: 0.30, blue: 0.80, alpha: 1).setFill()
NSBezierPath(roundedRect: wheel, xRadius: 26, yRadius: 26).fill()
NSColor.white.withAlphaComponent(0.55).setFill()
for i in 0..<3 {
    let y = wheel.minY + 28 + CGFloat(i) * 24
    NSBezierPath(roundedRect: CGRect(x: wheel.minX + 12, y: y, width: wheel.width - 24, height: 7),
                 xRadius: 3.5, yRadius: 3.5).fill()
}

// Up / down chevrons on either side of the mouse: "fixed steps per notch".
func chevron(centerX: CGFloat, centerY: CGFloat, up: Bool) {
    let w: CGFloat = 46, h: CGFloat = 26
    let dir: CGFloat = up ? 1 : -1
    let p = NSBezierPath()
    p.move(to: CGPoint(x: centerX - w, y: centerY - dir * h))
    p.line(to: CGPoint(x: centerX, y: centerY + dir * h))
    p.line(to: CGPoint(x: centerX + w, y: centerY - dir * h))
    p.lineWidth = 26
    p.lineCapStyle = .round
    p.lineJoinStyle = .round
    p.stroke()
}
NSColor.white.withAlphaComponent(0.92).setStroke()
for x in [CGFloat(232), 792] {
    chevron(centerX: x, centerY: 600, up: true)
    chevron(centerX: x, centerY: 520, up: true)
    chevron(centerX: x, centerY: 410, up: false)
    chevron(centerX: x, centerY: 330, up: false)
}

NSGraphicsContext.restoreGraphicsState()

guard let png = rep.representation(using: .png, properties: [:]) else { fatalError("PNG encode failed") }
try png.write(to: URL(fileURLWithPath: output))
print("wrote \(output)")
