import Foundation
import Observation

/// State shared by the menu bar label and the popover.
///
/// Popover UI state lives here as well instead of in `@State` properties:
/// in recent SDKs `@State` is a macro whose plugin ships only with Xcode,
/// and this app builds with the Command Line Tools alone.
@MainActor
@Observable
final class AppState {
    private(set) var running: Record?
    private(set) var errorMessage: String?
    /// Tags of recent records, most recently used first, for suggestions.
    private(set) var recentTags: [String] = []
    private var now = Date.now
    var description = "" {
        didSet {
            let picked = Tags.suggestions(for: oldValue, from: recentTags)
                .contains { Tags.complete(oldValue, with: $0) == description }
            if picked {
                pickedSuggestion = true
                // Reset once the current key press or click is handled.
                Task { pickedSuggestion = false }
            }
        }
    }
    /// Whether the current event picked a tag suggestion.
    @ObservationIgnored private var pickedSuggestion = false
    var showsSettings = false

    init() {
        Task { await poll() }
        Task { await tick() }
    }

    /// Time since the running record started, e.g. "1:05:09".
    var elapsed: String? {
        guard let running else { return nil }
        let seconds = max(0, Int(now.timeIntervalSince(running.start)))
        return Duration.seconds(seconds).formatted(.time(pattern: .hourMinuteSecond))
    }

    /// Suggestions to complete the tag at the end of `description`.
    var tagSuggestions: [String] {
        Tags.suggestions(for: description, from: recentTags)
    }

    func refresh() async {
        await perform { running = try await $0.runningRecord() }
    }

    /// Loads the tags of the last 90 days, a compromise between finding
    /// rarely used tags and downloading every record each time.
    func loadRecentTags() async {
        let start = Date.now.addingTimeInterval(-90 * 24 * 60 * 60)
        await perform { recentTags = Tags.recent(in: try await $0.records(from: start, to: .now)) }
    }

    /// Starts a record on Return in the description field. Return on a
    /// highlighted suggestion submits the field as well, in the same event,
    /// but should only complete the tag.
    func submit() {
        guard !pickedSuggestion else { return }
        Task { await start() }
    }

    func start() async {
        let record = Record.started(description: description)
        await perform {
            try await $0.put(record)
            running = record
            description = ""
        }
    }

    func stop() async {
        guard let running else { return }
        await perform {
            try await $0.put(running.stopped())
            // Another record may still be running, e.g. one started in the web app.
            self.running = try await $0.runningRecord()
        }
    }

    /// Picks up records started or stopped elsewhere, e.g. in the web app.
    private func poll() async {
        while true {
            await refresh()
            try? await Task.sleep(for: .seconds(30))
        }
    }

    /// Drives `elapsed`. An explicit clock, because self-updating texts like
    /// `Text(date, style: .timer)` do not reliably update in the menu bar.
    private func tick() async {
        while true {
            now = .now
            try? await Task.sleep(for: .seconds(1))
        }
    }

    private func perform(_ action: (TimeTaggerClient) async throws -> Void) async {
        do {
            try await action(Config.client())
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
