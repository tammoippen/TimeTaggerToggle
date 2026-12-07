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
    private var now = Date.now
    var description = ""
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

    func refresh() async {
        await perform { running = try await $0.runningRecord() }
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
