import Foundation

/// User settings, stored in UserDefaults and edited in `SettingsView`.
/// The API token is kept in the keychain instead, see `KeychainItem`.
enum Config {
    static let serverURLKey = "serverURL"
    /// Where earlier versions kept the API token; it is moved to the keychain.
    static let legacyAPITokenKey = "apiToken"
    static let defaultServerURL = "https://timetagger.app/"

    static func serverURL(in defaults: UserDefaults = .standard) -> URL? {
        let value = defaults.string(forKey: serverURLKey) ?? defaultServerURL
        guard let url = URL(string: value.trimmingCharacters(in: .whitespaces)),
            ["http", "https"].contains(url.scheme)
        else { return nil }
        return url
    }

    static func webAppURL(in defaults: UserDefaults = .standard) -> URL? {
        serverURL(in: defaults)?.appending(path: "app/")
    }

    static func client(token: String, in defaults: UserDefaults = .standard) throws
        -> TimeTaggerClient
    {
        guard let url = serverURL(in: defaults) else { throw ConfigError.invalidServerURL }
        let token = token.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !token.isEmpty else { throw ConfigError.missingToken }
        return TimeTaggerClient(baseURL: url, token: token)
    }
}

enum ConfigError: LocalizedError {
    case invalidServerURL
    case missingToken

    var errorDescription: String? {
        switch self {
        case .invalidServerURL: "Set an http(s) server URL in the settings."
        case .missingToken: "Set your API token in the settings."
        }
    }
}
