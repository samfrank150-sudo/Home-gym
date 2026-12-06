import XCTest
@testable import GymCore

final class GymCoreTests: XCTestCase {
    func testStandardHeartRatePackets() {
        XCTAssertEqual(HeartMeasurement.parse(Data([0, 158]))?.bpm, 158)
        XCTAssertEqual(HeartMeasurement.parse(Data([1, 3, 1]))?.bpm, 259)
        XCTAssertEqual(HeartMeasurement.parse(Data([6, 159]))?.contact, true)
        XCTAssertEqual(HeartMeasurement.parse(Data([4, 159]))?.contact, false)
        XCTAssertNil(HeartMeasurement.parse(Data([1, 159])))
        XCTAssertNil(HeartMeasurement.parse(Data([8, 159])))
        XCTAssertNotNil(HeartMeasurement.parse(Data([24, 159, 0, 0, 0, 4])))
        XCTAssertNil(HeartMeasurement.parse(Data([16, 159, 4])))
        XCTAssertNil(HeartMeasurement.parse(Data([0, 0])))
    }
    func testZoneBoundaries() {
        let z = Zones()
        XCTAssertTrue(z.valid)
        XCTAssertNil(z.index(94))
        for (bpm, expected) in [(95, 0), (114, 0), (115, 1), (133, 1), (134, 2), (158, 2), (159, 3), (173, 3), (174, 4), (189, 4), (200, 4)] { XCTAssertEqual(z.index(bpm), expected) }
        var invalid = z; invalid.starts[2] = 114; XCTAssertFalse(invalid.valid)
    }
    func testStaleHeartRateDoesNotFillGaps() {
        let t = Date(timeIntervalSince1970: 100)
        var s = Session(workout: "Upper", zones: Zones(), weightKG: 75)
        s.add(from: t, to: t.addingTimeInterval(20), activity: .run, bpm: 160, sampleAt: t)
        XCTAssertEqual(s.elapsed, 20)
        XCTAssertEqual(s.measuredSeconds, 5)
        XCTAssertEqual(s.highSeconds, 5)
        XCTAssertEqual(s.missingSeconds, 15)
        XCTAssertEqual(s.averageHR, 160)
        s.add(from: t.addingTimeInterval(20), to: t.addingTimeInterval(30), activity: .bike, bpm: nil, sampleAt: nil)
        XCTAssertEqual(s.elapsed, 30)
        XCTAssertEqual(s.activitySeconds["Run"], 20)
        XCTAssertEqual(s.activitySeconds["Bike"], 10)
        XCTAssertEqual(s.highSeconds, 5)
        XCTAssertEqual(s.estimatedCalories, (8 * 20.0 + 6 * 10.0) * 3.5 * 75 / 200 / 60, accuracy: 0.0001)
    }
    func testPointsAccumulateAcrossActivitiesAndPartialMinutes() {
        let t = Date(timeIntervalSince1970: 0)
        var s = Session(workout: "Full", zones: Zones(), weightKG: 75)
        for i in 0..<119 {
            let from = t.addingTimeInterval(Double(i))
            s.add(from: from, to: from.addingTimeInterval(1), activity: i < 30 ? .run : .strength, bpm: 159, sampleAt: from)
        }
        XCTAssertEqual(s.points, 1)
        XCTAssertEqual(s.highSeconds, 119)
        let from = t.addingTimeInterval(119)
        s.add(from: from, to: from.addingTimeInterval(1), activity: .bike, bpm: 174, sampleAt: from)
        XCTAssertEqual(s.points, 2)
        XCTAssertEqual(s.zoneSeconds[3], 119)
        XCTAssertEqual(s.zoneSeconds[4], 1)
    }
    func testBoardCatchUpAndSessionIndependence() {
        var board = BoardClock()
        XCTAssertEqual(board.remaining(count: 3), 900)
        board.elapsed = 900; XCTAssertEqual(board.index(count: 3), 1); XCTAssertEqual(board.remaining(count: 3), 900)
        board.elapsed = 1850; XCTAssertEqual(board.index(count: 3), 2); XCTAssertEqual(board.remaining(count: 3), 850)
        board.elapsed = 2800; XCTAssertTrue(board.complete(count: 3)); XCTAssertEqual(board.index(count: 3), 2)
    }
    func testCSVAndPersistenceRoundTrip() throws {
        var s = Session(workout: "Upper, \"test\"", zones: Zones(), weightKG: 75)
        s.elapsed = 2; s.interrupted = true
        let decoded = try JSONDecoder().decode(Session.self, from: JSONEncoder().encode(s))
        XCTAssertEqual(decoded.id, s.id)
        XCTAssertTrue(decoded.interrupted)
        let csv = SessionCSV.export([s])
        XCTAssertTrue(csv.contains("\"Upper, \"\"test\"\"\""))
        XCTAssertTrue(csv.contains("estimated_kcal"))
        XCTAssertTrue(csv.hasSuffix("\r\n"))
    }
}
