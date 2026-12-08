import AppKit
import SwiftUI

/// Content of the popover that opens from the menu bar icon.
struct MenuView: View {
    @Bindable var state: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if state.showsSettings {
                SettingsView(token: $state.tokenDraft) {
                    Task { await state.closeSettings() }
                }
            } else if let record = state.running {
                runningRecord(record)
            } else {
                startForm
            }
            if let error = state.errorMessage {
                Text(error).font(.caption).foregroundStyle(.red)
            }
            Divider()
            HStack {
                if let url = Config.webAppURL() {
                    Link("Open TimeTagger", destination: url)
                }
                Spacer()
                Group {
                    Button("Settings", systemImage: "gearshape") {
                        if state.showsSettings {
                            Task { await state.closeSettings() }
                        } else {
                            state.openSettings()
                        }
                    }
                    Button("Quit", systemImage: "power") { NSApplication.shared.terminate(nil) }
                }
                .labelStyle(.iconOnly)
            }
            .buttonStyle(.borderless)
        }
        .padding()
        .frame(width: 320)
        .task {
            await state.refresh()
            await state.loadRecentTags()
        }
    }

    private func runningRecord(_ record: Record) -> some View {
        HStack {
            VStack(alignment: .leading) {
                Text(record.ds.flatMap { $0.isEmpty ? nil : $0 } ?? "No description")
                    .lineLimit(2)
                Text(state.elapsed ?? "")
                    .font(.title2.monospacedDigit())
            }
            Spacer()
            Button("Stop") { Task { await state.stop() } }
        }
    }

    private var startForm: some View {
        HStack {
            TextField("What are you working on? #tag", text: $state.description)
                .textFieldStyle(.roundedBorder)
                .textInputSuggestions(state.tagSuggestions, id: \.self) { tag in
                    Text(tag).textInputCompletion(Tags.complete(state.description, with: tag))
                }
                .onSubmit { state.submit() }
            Button("Start") { Task { await state.start() } }
        }
    }
}
