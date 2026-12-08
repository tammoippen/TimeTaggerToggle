import Foundation
import Testing

@testable import TimeTaggerToggle

struct RecordTests {
    let startDate = Date(timeIntervalSince1970: 1_700_000_000)

    @Test func startedRecordIsRunning() {
        let record = Record.started(description: "coding #work", at: startDate)

        #expect(record.isRunning)
        #expect(record.t1 == 1_700_000_000)
        #expect(record.mt == 1_700_000_000)
        #expect(record.ds == "coding #work")
        #expect(record.key.count == 8)
    }

    @Test func startedRecordsGetUniqueKeys() {
        #expect(Record.started(description: "").key != Record.started(description: "").key)
    }

    @Test func stoppedRecordEndsAtGivenTime() {
        let record = Record.started(description: "", at: startDate)
            .stopped(at: startDate.addingTimeInterval(90))

        #expect(!record.isRunning)
        #expect(record.t2 == 1_700_000_090)
        #expect(record.mt == 1_700_000_090)
    }

    @Test func stoppingInTheStartSecondStillEndsTheRecord() {
        let record = Record.started(description: "", at: startDate).stopped(at: startDate)

        #expect(!record.isRunning)
        #expect(record.t2 == record.t1 + 1)
    }

    @Test func decodesServerRecordWithoutDescription() throws {
        let json = #"{"key": "abcdefgh", "mt": 3, "t1": 1, "t2": 1, "st": 3.5}"#

        let record = try JSONDecoder().decode(Record.self, from: Data(json.utf8))

        #expect(record == Record(key: "abcdefgh", t1: 1, t2: 1, mt: 3, ds: nil))
    }
}
