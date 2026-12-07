import Observation

/// State shared by the menu bar label and the popover.
///
/// Popover UI state lives here as well instead of in `@State` properties:
/// in recent SDKs `@State` is a macro whose plugin ships only with Xcode,
/// and this app builds with the Command Line Tools alone.
@MainActor
@Observable
final class AppState {
    var showsSettings = false
}
