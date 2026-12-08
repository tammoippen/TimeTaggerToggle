import SwiftUI

/// Edits the server URL, saved as you type, and the API token, saved by `done`.
struct SettingsView: View {
    @AppStorage(Config.serverURLKey) private var serverURL = Config.defaultServerURL
    @Binding var token: String
    let done: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Server URL").font(.headline)
            TextField(Config.defaultServerURL, text: $serverURL)
            Text("Self-hosted servers usually end in /timetagger/.")
                .font(.caption).foregroundStyle(.secondary)

            Text("API token").font(.headline)
            SecureField("Paste token", text: $token)
            Text("Find it in the web app under Account. Saved in your keychain.")
                .font(.caption).foregroundStyle(.secondary)

            HStack {
                Spacer()
                Button("Done", action: done).keyboardShortcut(.defaultAction)
            }
        }
        .textFieldStyle(.roundedBorder)
    }
}
