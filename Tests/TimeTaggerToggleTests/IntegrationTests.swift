import Foundation
import Testing

@testable import TimeTaggerToggle

/// Set up by `make test-integration`, which starts a server in Docker.
private let serverClient: TimeTaggerClient? = {
    let env = ProcessInfo.processInfo.environment
    guard let url = env["TIMETAGGER_URL"].flatMap(URL.init(string:)),
        let token = env["TIMETAGGER_TOKEN"]
    else { return nil }
    return TimeTaggerClient(baseURL: url, token: token)
}()

@Suite(.enabled(if: serverClient != nil, "needs TIMETAGGER_URL and TIMETAGGER_TOKEN"))
struct IntegrationTests {
    @Test func startAndStopRecord() async throws {
        let client = try #require(serverClient)
        let record = Record.started(description: "integration test #test")

        try await client.put(record)
        #expect(try await client.runningRecord()?.key == record.key)

        try await client.put(record.stopped())
        #expect(try await client.runningRecord()?.key != record.key)
        let recent = try await client.records(from: record.start, to: .now)
        #expect(recent.contains { $0.key == record.key })
    }

    @Test func invalidTokenIsReported() async throws {
        let client = TimeTaggerClient(baseURL: try #require(serverClient).baseURL, token: "invalid")

        let error = await #expect(throws: TimeTaggerError.self) { try await client.runningRecord() }

        #expect(error?.errorDescription == "Not authorized, check the API token.")
    }
}
