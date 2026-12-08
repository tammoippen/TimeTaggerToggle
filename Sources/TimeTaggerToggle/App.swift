import AppKit
import SwiftUI

@main
struct TimeTaggerToggleApp: App {
    let state = AppState()

    var body: some Scene {
        MenuBarExtra {
            MenuView(state: state)
        } label: {
            MenuBarLabel(state: state)
        }
        .menuBarExtraStyle(.window)
        // Without this the window grows with its content but never shrinks back.
        .windowResizability(.contentSize)
    }
}

/// Stopwatch icon, followed by the elapsed time while a record is running.
struct MenuBarLabel: View {
    let state: AppState

    /// The stopwatch of the app icon, bundled as SVG, as a template image so it
    /// adapts to the menu bar. Falls back to a system symbol outside the bundle.
    private static let icon: NSImage = {
        guard let url = Bundle.main.url(forResource: "stopwatch", withExtension: "svg"),
            let image = NSImage(contentsOf: url)
        else { return NSImage(systemSymbolName: "stopwatch", accessibilityDescription: nil)! }
        image.size = NSSize(width: 20, height: 20)
        image.isTemplate = true
        return image
    }()

    var body: some View {
        Image(nsImage: state.elapsed.map(Self.icon(with:)) ?? Self.icon)
    }

    /// The icon followed by `text` in one template image. The menu bar ignores
    /// the font of a label's `Text`, and with proportional digits the item
    /// would change its width every second.
    private static func icon(with text: String) -> NSImage {
        let font = NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        let textSize = text.size(withAttributes: [.font: font])
        let spacing = 2.0
        let size = NSSize(
            width: icon.size.width + spacing + textSize.width.rounded(.up),
            height: max(icon.size.height, textSize.height))
        let iconOrigin = NSPoint(x: 0, y: (size.height - icon.size.height) / 2)
        // One point above center puts the digits level with those of the clock.
        let textOrigin = NSPoint(
            x: icon.size.width + spacing, y: (size.height - textSize.height) / 2 + 1)
        let image = NSImage(size: size, flipped: false) { _ in
            icon.draw(in: NSRect(origin: iconOrigin, size: icon.size))
            text.draw(at: textOrigin, withAttributes: [.font: font])
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = text
        return image
    }
}
