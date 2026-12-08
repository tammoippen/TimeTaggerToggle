import Foundation

/// Minimal client for the TimeTagger web API,
/// see https://timetagger.readthedocs.io/en/latest/webapi/
struct TimeTaggerClient: Sendable {
    /// Server root including the path prefix, e.g. `https://timetagger.app/`
    /// or `http://localhost:8080/timetagger/` for a self-hosted server.
    let baseURL: URL
    /// API token from the web app's account page.
    let token: String

    /// The most recently started running record, if any.
    func runningRecord(now: Date = .now) async throws -> Record? {
        try await records(from: .distantPast, to: now, runningOnly: true).max { $0.t1 < $1.t1 }
    }

    /// The records that overlap the given time range.
    func records(from: Date, to: Date, runningOnly: Bool = false) async throws -> [Record] {
        let t1 = max(0, Int(from.timeIntervalSince1970))
        let t2 = Int(to.timeIntervalSince1970) + 1
        var query = [
            URLQueryItem(name: "timerange", value: "\(t1)-\(t2)"),
            // Deleted records are kept as hidden records.
            URLQueryItem(name: "hidden", value: "false"),
        ]
        if runningOnly {
            query.append(URLQueryItem(name: "running", value: "true"))
        }
        let response: RecordsResponse = try await send(request("records", query: query))
        return response.records
    }

    /// Creates the record, or updates it if its key already exists.
    func put(_ record: Record) async throws {
        var request = request("records")
        request.httpMethod = "PUT"
        request.httpBody = try JSONEncoder().encode([record])
        let response: PutResponse = try await send(request)
        guard response.accepted.contains(record.key) else {
            throw TimeTaggerError.rejected(response.errors.joined(separator: "; "))
        }
    }

    func request(_ endpoint: String, query: [URLQueryItem] = []) -> URLRequest {
        var url = baseURL.appending(path: "api/v2/\(endpoint)")
        if !query.isEmpty {
            url.append(queryItems: query)
        }
        var request = URLRequest(url: url)
        request.setValue(token, forHTTPHeaderField: "authtoken")
        return request
    }

    private func send<Response: Decodable>(_ request: URLRequest) async throws -> Response {
        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else {
            throw TimeTaggerError.http(status: status, body: String(decoding: data, as: UTF8.self))
        }
        return try JSONDecoder().decode(Response.self, from: data)
    }

    private struct RecordsResponse: Decodable {
        let records: [Record]
    }

    private struct PutResponse: Decodable {
        let accepted: [String]
        let errors: [String]
    }
}

enum TimeTaggerError: LocalizedError, Equatable {
    case http(status: Int, body: String)
    case rejected(String)

    var errorDescription: String? {
        switch self {
        case .http(status: 401, _), .http(status: 403, _):
            "Not authorized, check the API token."
        case .http(status: 404, _):
            "Not found, check the server URL."
        case .http(let status, let body):
            "Server error \(status): \(body.prefix(200))"
        case .rejected(let reason):
            "Record rejected: \(reason)"
        }
    }
}
