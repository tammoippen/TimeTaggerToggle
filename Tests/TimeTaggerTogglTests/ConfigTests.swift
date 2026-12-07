import Foundation
import Testing

@testable import TimeTaggerToggl

struct ConfigTests {
    let defaults = UserDefaults(suiteName: "ConfigTests-\(UUID())")!

    @Test func defaultsToTimeTaggerApp() {
        #expect(Config.serverURL(in: defaults)?.absoluteString == "https://timetagger.app/")
    }

    @Test func webAppIsBelowServerURL() {
        defaults.set("http://localhost:8080/timetagger/", forKey: Config.serverURLKey)

        #expect(
            Config.webAppURL(in: defaults)?.absoluteString
                == "http://localhost:8080/timetagger/app/")
    }

    @Test func rejectsServerURLWithoutScheme() {
        defaults.set("localhost:8080/timetagger/", forKey: Config.serverURLKey)

        #expect(Config.serverURL(in: defaults) == nil)
        #expect(throws: ConfigError.invalidServerURL) { try Config.client(from: defaults) }
    }

    @Test func requiresToken() {
        defaults.set("  \n", forKey: Config.apiTokenKey)

        #expect(throws: ConfigError.missingToken) { try Config.client(from: defaults) }
    }

    @Test func trimsPastedValues() throws {
        defaults.set(" http://localhost:8080/timetagger/ ", forKey: Config.serverURLKey)
        defaults.set(" t0k3n\n", forKey: Config.apiTokenKey)

        let client = try Config.client(from: defaults)

        #expect(client.baseURL.absoluteString == "http://localhost:8080/timetagger/")
        #expect(client.token == "t0k3n")
    }
}
