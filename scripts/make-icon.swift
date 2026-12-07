// Renders the app icon into an .iconset folder: the menu bar's stopwatch
// symbol in dark gray on a smooth blue gradient.
// Usage: swift scripts/make-icon.swift <output.iconset>
import AppKit

let darkGray = NSColor(srgbRed: 0.17, green: 0.18, blue: 0.21, alpha: 1)
let topBlue = NSColor(srgbRed: 0.45, green: 0.74, blue: 0.98, alpha: 1)
let bottomBlue = NSColor(srgbRed: 0.18, green: 0.45, blue: 0.88, alpha: 1)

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

    // The symbol, centered and about half as tall as the square.
    let config = NSImage.SymbolConfiguration(pointSize: 400, weight: .medium)
        .applying(NSImage.SymbolConfiguration(paletteColors: [darkGray]))
    let symbol = NSImage(systemSymbolName: "stopwatch", accessibilityDescription: nil)!
        .withSymbolConfiguration(config)!
    let height: CGFloat = 500
    let width = height * symbol.size.width / symbol.size.height
    symbol.draw(in: NSRect(x: 512 - width / 2, y: 512 - height / 2, width: width, height: height))

    NSGraphicsContext.current = nil
    return rep.representation(using: .png, properties: [:])!
}

let output = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
for points in [16, 32, 128, 256, 512] {
    for factor in [1, 2] {
        let name = "icon_\(points)x\(points)\(factor == 2 ? "@2x" : "").png"
        try render(pixels: points * factor).write(to: output.appending(path: name))
    }
}
