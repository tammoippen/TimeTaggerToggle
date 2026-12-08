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
    private(set) var showsSettings = false
    /// The token field of the settings, saved when they close.
    var tokenDraft = ""
    /// The API token. Read from the keychain only at launch: a build with
    /// another signature makes every read ask for the login password.
    @ObservationIgnored private var token = ""

    init() {
        loadToken()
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

    func openSettings() {
        tokenDraft = token
        showsSettings = true
    }

    /// Saves a changed token to the keychain (an empty one deletes it) and
    /// checks the new settings. Keeps the settings open if saving fails.
    func closeSettings() async {
        let draft = tokenDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        if draft != token {
            do {
                if draft.isEmpty {
                    try KeychainItem.apiToken.delete()
                } else {
                    try KeychainItem.apiToken.save(draft)
                }
                token = draft
            } catch {
                errorMessage = error.localizedDescription
                return
            }
        }
        showsSettings = false
        await refresh()
    }

    /// Reads the token, after moving one that earlier versions kept in
    /// UserDefaults into the keychain.
    private func loadToken() {
        let defaults = UserDefaults.standard
        do {
            if let legacy = defaults.string(forKey: Config.legacyAPITokenKey) {
                if !legacy.isEmpty {
                    try KeychainItem.apiToken.save(legacy)
                }
                defaults.removeObject(forKey: Config.legacyAPITokenKey)
            }
            token = try KeychainItem.apiToken.read() ?? ""
        } catch {
            errorMessage = error.localizedDescription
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
            try await action(Config.client(token: token))
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
