import AppKit
import SwiftUI

@main
struct TimeTaggerTogglApp: App {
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
        Image(nsImage: Self.icon)
        if let elapsed = state.elapsed {
            Text(elapsed)
        }
    }
}
