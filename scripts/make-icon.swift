// Renders the app icon into an .iconset folder: a stopwatch glyph (an SVG
// using `currentColor`) in dark gray on a smooth blue gradient.
// With a .png output it renders only the glyph, as the layer for Icon Composer
// (actool drops SVG strokes, and the glyph is drawn with strokes only).
// Usage: swift scripts/make-icon.swift <glyph.svg> <output.iconset | layer.png>
import AppKit

let darkGray = "#2B2E36"
let topBlue = NSColor(srgbRed: 0.45, green: 0.74, blue: 0.98, alpha: 1)
let bottomBlue = NSColor(srgbRed: 0.18, green: 0.45, blue: 0.88, alpha: 1)

let svg = try String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8)
let glyph = NSImage(data: Data(svg.replacingOccurrences(of: "currentColor", with: darkGray).utf8))!

/// Runs `draw` on a 1024×1024 canvas, scaled to `pixels`, and returns a PNG.
func png(pixels: Int, draw: (_ scale: CGFloat) -> Void) -> Data {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8,
        samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
        bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let scale = CGFloat(pixels) / 1024
    NSGraphicsContext.current!.cgContext.scaleBy(x: scale, y: scale)
    draw(scale)
    NSGraphicsContext.current = nil
    return rep.representation(using: .png, properties: [:])!
}

/// Draws `glyph` centered in a square of `size`; its view box has some padding built in.
func drawGlyph(size: CGFloat) {
    glyph.draw(in: NSRect(x: 512 - size / 2, y: 512 - size / 2, width: size, height: size))
}

func drawIcon(scale: CGFloat) {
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
    drawGlyph(size: 620)
}

let output = URL(fileURLWithPath: CommandLine.arguments[2])
if output.pathExtension == "png" {
    // Icon Composer's canvas is the whole icon shape, so the glyph gets larger.
    try png(pixels: 1024) { _ in drawGlyph(size: 768) }.write(to: output)
} else {
    try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
    for points in [16, 32, 128, 256, 512] {
        for factor in [1, 2] {
            let name = "icon_\(points)x\(points)\(factor == 2 ? "@2x" : "").png"
            try png(pixels: points * factor, draw: drawIcon).write(to: output.appending(path: name))
        }
    }
}
