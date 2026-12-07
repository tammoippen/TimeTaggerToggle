import AppKit
import SwiftUI

@main
struct TimeTaggerTogglApp: App {
    var body: some Scene {
        MenuBarExtra {
            Button("Quit") { NSApplication.shared.terminate(nil) }
                .padding()
        } label: {
            Image(systemName: "stopwatch")
        }
        .menuBarExtraStyle(.window)
    }
}
