import Foundation
import Testing

@testable import TimeTaggerToggle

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
        #expect(throws: ConfigError.invalidServerURL) {
            try Config.client(token: "t0k3n", in: defaults)
        }
    }

    @Test func requiresToken() {
        #expect(throws: ConfigError.missingToken) {
            try Config.client(token: "  \n", in: defaults)
        }
    }

    @Test func trimsPastedValues() throws {
        defaults.set(" http://localhost:8080/timetagger/ ", forKey: Config.serverURLKey)

        let client = try Config.client(token: " t0k3n\n", in: defaults)

        #expect(client.baseURL.absoluteString == "http://localhost:8080/timetagger/")
        #expect(client.token == "t0k3n")
    }
}
