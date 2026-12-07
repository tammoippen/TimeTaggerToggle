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

    var body: some View {
        if let elapsed = state.elapsed {
            Image(systemName: "stopwatch.fill")
            Text(elapsed)
        } else {
            Image(systemName: "stopwatch")
        }
    }
}
