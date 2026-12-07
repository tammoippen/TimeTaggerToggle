import Foundation

/// A time record as stored by TimeTagger. Field names mirror the web API:
/// `t1`/`t2` are start/end and `mt` the modification time (all Unix seconds),
/// `ds` is the description including `#tags`. A record is running while `t1 == t2`.
struct Record: Codable, Equatable, Sendable {
    var key: String
    var t1: Int
    var t2: Int
    var mt: Int
    var ds: String?

    var isRunning: Bool { t1 == t2 }
    var start: Date { Date(timeIntervalSince1970: TimeInterval(t1)) }

    /// A new running record.
    static func started(description: String, at date: Date = .now) -> Record {
        let now = Int(date.timeIntervalSince1970)
        return Record(key: makeKey(), t1: now, t2: now, mt: now, ds: description)
    }

    /// A copy that ends at `date`. Ends at least one second after the start,
    /// because `t1 == t2` would mean the record is still running.
    func stopped(at date: Date = .now) -> Record {
        let now = Int(date.timeIntervalSince1970)
        var record = self
        record.t2 = max(now, t1 + 1)
        record.mt = now
        return record
    }

    /// Random 8-letter key, the same format the TimeTagger web app uses.
    private static func makeKey() -> String {
        let letters = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"
        return String((0..<8).map { _ in letters.randomElement()! })
    }
}
