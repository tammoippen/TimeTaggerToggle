import SwiftUI

/// Edits the server URL and API token; changes are saved as you type.
struct SettingsView: View {
    @AppStorage(Config.serverURLKey) private var serverURL = Config.defaultServerURL
    @AppStorage(Config.apiTokenKey) private var apiToken = ""
    let done: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Server URL").font(.headline)
            TextField(Config.defaultServerURL, text: $serverURL)
            Text("Self-hosted servers usually end in /timetagger/.")
                .font(.caption).foregroundStyle(.secondary)

            Text("API token").font(.headline)
            SecureField("Paste token", text: $apiToken)
            Text("Find it in the web app under Account.")
                .font(.caption).foregroundStyle(.secondary)

            HStack {
                Spacer()
                Button("Done", action: done).keyboardShortcut(.defaultAction)
            }
        }
        .textFieldStyle(.roundedBorder)
    }
}
