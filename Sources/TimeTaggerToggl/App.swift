import SwiftUI

@main
struct TimeTaggerTogglApp: App {
    let state = AppState()

    var body: some Scene {
        MenuBarExtra {
            MenuView(state: state)
        } label: {
            Image(systemName: "stopwatch")
        }
        .menuBarExtraStyle(.window)
    }
}
