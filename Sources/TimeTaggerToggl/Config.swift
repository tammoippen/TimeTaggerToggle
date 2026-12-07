import Foundation

/// User settings, stored in UserDefaults and edited in `SettingsView`.
enum Config {
    static let serverURLKey = "serverURL"
    static let apiTokenKey = "apiToken"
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

    static func client(from defaults: UserDefaults = .standard) throws -> TimeTaggerClient {
        guard let url = serverURL(in: defaults) else { throw ConfigError.invalidServerURL }
        let token =
            defaults.string(forKey: apiTokenKey)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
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
