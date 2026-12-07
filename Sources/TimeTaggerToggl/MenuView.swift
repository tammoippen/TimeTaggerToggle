import AppKit
import SwiftUI

/// Content of the popover that opens from the menu bar icon.
struct MenuView: View {
    let state: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if state.showsSettings {
                SettingsView { state.showsSettings = false }
                Divider()
            }
            HStack {
                Spacer()
                Button("Settings", systemImage: "gearshape") { state.showsSettings.toggle() }
                Button("Quit", systemImage: "power") { NSApplication.shared.terminate(nil) }
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
        }
        .padding()
        .frame(width: 320)
    }
}
