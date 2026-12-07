// Renders the app icon into an .iconset folder: a stopwatch glyph (an SVG
// using `currentColor`) in dark gray on a smooth blue gradient.
// Usage: swift scripts/make-icon.swift <glyph.svg> <output.iconset>
import AppKit

let darkGray = "#2B2E36"
let topBlue = NSColor(srgbRed: 0.45, green: 0.74, blue: 0.98, alpha: 1)
let bottomBlue = NSColor(srgbRed: 0.18, green: 0.45, blue: 0.88, alpha: 1)

let svg = try String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8)
let glyph = NSImage(data: Data(svg.replacingOccurrences(of: "currentColor", with: darkGray).utf8))!

/// Draws the icon on a 1024×1024 canvas, scaled to `pixels`.
func render(pixels: Int) -> Data {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8,
        samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
        bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let scale = CGFloat(pixels) / 1024
    NSGraphicsContext.current!.cgContext.scaleBy(x: scale, y: scale)

    // Rounded square on Apple's macOS icon grid, with a soft drop shadow
    // (shadows are not affected by the scaling, hence the explicit factor).
    let body = NSBezierPath(
        roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 185, yRadius: 185)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = .black.withAlphaComponent(0.3)
    shadow.shadowOffset = NSSize(width: 0, height: -10 * scale)
    shadow.shadowBlurRadius = 20 * scale
    shadow.set()
    bottomBlue.setFill()
    body.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(starting: bottomBlue, ending: topBlue)!.draw(in: body, angle: 90)

    // The glyph, centered; its 24×24 view box has some padding built in.
    let size: CGFloat = 620
    glyph.draw(in: NSRect(x: 512 - size / 2, y: 512 - size / 2, width: size, height: size))

    NSGraphicsContext.current = nil
    return rep.representation(using: .png, properties: [:])!
}

let output = URL(fileURLWithPath: CommandLine.arguments[2])
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
for points in [16, 32, 128, 256, 512] {
    for factor in [1, 2] {
        let name = "icon_\(points)x\(points)\(factor == 2 ? "@2x" : "").png"
        try render(pixels: points * factor).write(to: output.appending(path: name))
    }
}
