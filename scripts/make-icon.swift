// Draws the app icon: a sun rising over a horizon on deep green.
// Usage: swift scripts/make-icon.swift <out-dir>
// Writes icon-ios.png (full-bleed 1024) and icon-mac-<size>.png (rounded, with margin).
import AppKit

let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."
let green = NSColor(srgbRed: 0.18, green: 0.43, blue: 0.36, alpha: 1)
let cream = NSColor(srgbRed: 0.97, green: 0.98, blue: 0.96, alpha: 1)
let coral = NSColor(srgbRed: 1.0, green: 0.48, blue: 0.36, alpha: 1)

func draw(size: Int, mac: Bool) -> Data {
    let s = CGFloat(size)
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let ctx = NSGraphicsContext.current!.cgContext

    // Canvas: full bleed for iOS (the system masks it); macOS gets the standard inset squircle.
    let inset: CGFloat = mac ? s * 0.098 : 0
    let r = CGRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let path = mac ? NSBezierPath(roundedRect: r, xRadius: r.width * 0.225, yRadius: r.width * 0.225) : NSBezierPath(rect: r)
    if mac {
        ctx.setShadow(offset: CGSize(width: 0, height: -s * 0.01), blur: s * 0.03, color: NSColor.black.withAlphaComponent(0.3).cgColor)
    }
    green.setFill(); path.fill()
    ctx.setShadow(offset: .zero, blur: 0, color: nil)
    path.addClip()

    let u = r.width
    let cx = r.midX, horizon = r.minY + u * 0.40
    // Sun (upper part of a circle above the horizon)
    let sunR = u * 0.22
    cream.setFill()
    NSBezierPath(ovalIn: CGRect(x: cx - sunR, y: horizon - sunR * 0.35, width: sunR * 2, height: sunR * 2)).fill()
    // Ground below horizon
    green.setFill()
    NSBezierPath(rect: CGRect(x: r.minX, y: r.minY, width: u, height: horizon - r.minY)).fill()
    // Horizon line
    cream.setFill()
    NSBezierPath(roundedRect: CGRect(x: r.minX + u * 0.17, y: horizon - u * 0.018, width: u * 0.66, height: u * 0.036),
                 xRadius: u * 0.018, yRadius: u * 0.018).fill()
    // Small coral note below — "today's one thing"
    coral.setFill()
    NSBezierPath(roundedRect: CGRect(x: cx - u * 0.12, y: horizon - u * 0.15, width: u * 0.24, height: u * 0.036),
                 xRadius: u * 0.018, yRadius: u * 0.018).fill()

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

try! draw(size: 1024, mac: false).write(to: URL(fileURLWithPath: out + "/icon-ios.png"))
for px in [16, 32, 64, 128, 256, 512, 1024] {
    try! draw(size: px, mac: true).write(to: URL(fileURLWithPath: out + "/icon-mac-\(px).png"))
}
print("icons written to \(out)")
