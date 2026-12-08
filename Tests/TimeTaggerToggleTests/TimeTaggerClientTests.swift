import Foundation
import Testing

@testable import TimeTaggerToggle

struct TimeTaggerClientTests {
    @Test(arguments: ["http://localhost:8080/timetagger/", "http://localhost:8080/timetagger"])
    func requestTargetsAPIBelowServerURL(serverURL: String) throws {
        let client = TimeTaggerClient(baseURL: try #require(URL(string: serverURL)), token: "t0k3n")

        let request = client.request("records", query: [URLQueryItem(name: "running", value: "1")])

        #expect(
            request.url?.absoluteString
                == "http://localhost:8080/timetagger/api/v2/records?running=1")
        #expect(request.value(forHTTPHeaderField: "authtoken") == "t0k3n")
    }

    @Test func requestWithoutQueryHasNoQueryString() throws {
        let client = TimeTaggerClient(
            baseURL: try #require(URL(string: "https://timetagger.app/")), token: "")

        #expect(
            client.request("records").url?.absoluteString == "https://timetagger.app/api/v2/records"
        )
    }
}
