import XCTest
@testable import GymCore

final class BackgroundTrackingTests: XCTestCase {
    private let epoch = Date(timeIntervalSince1970: 1000)
    private func at(_ seconds: Double) -> Date { epoch.addingTimeInterval(seconds) }
    private func workout() throws -> LibraryWorkout {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "foundation-six-weeks", withExtension: "json", subdirectory: "Fixtures"))
        return try WorkoutLibrary.decode(Data(contentsOf: url)).workouts[0]
    }
    private func tracker(_ workout: LibraryWorkout) -> WorkoutTracker {
        var tracker = WorkoutTracker()
        var session = Session(workout: workout.name, zones: Zones(), weightKG: 75)
        session.workoutId = workout.id; session.started = epoch
        tracker.select(.bike, at: epoch, workout: workout)
        tracker.begin(session, at: epoch)
        return tracker
    }
    func testBackgroundNotificationsAccumulateEverySampleWithoutForegroundTicks() throws {
        let w = try workout(); var t = tracker(w)
        t.setBackground(true, at: at(0), workout: w)
        // Vary HR through every zone; there is NO foreground timer in this test.
        for second in 0..<180 {
            let bpm = second < 60 ? 160 : second < 120 ? 140 : 175
            t.receive(HeartSample(at: at(Double(second)), bpm: bpm, background: true), workout: w)
        }
        t.setBackground(false, at: at(180), workout: w)
        let s = try XCTUnwrap(t.session)
        XCTAssertEqual(s.elapsed, 180)
        XCTAssertEqual(s.activitySeconds["Bike"], 180)
        XCTAssertEqual(s.measuredSeconds, 180)
        XCTAssertEqual(s.zoneSeconds[2], 60)
        XCTAssertEqual(s.zoneSeconds[3], 60)
        XCTAssertEqual(s.zoneSeconds[4], 60)
        XCTAssertEqual(s.highSeconds, 120)
        XCTAssertEqual(s.points, 2)
        XCTAssertEqual(s.backgroundElapsedSeconds, 180)
        XCTAssertEqual(s.backgroundMeasuredSeconds, 180)
        XCTAssertEqual(s.heartSamples?.count, 180)
        XCTAssertEqual(s.estimatedCalories, 6 * 3.5 * 75 / 200 * 3, accuracy: 0.0001)
        XCTAssertEqual(t.board.elapsed, 0)
        // Foreground catch-up at the same timestamp must not double count.
        t.advance(to: at(180), workout: w)
        XCTAssertEqual(t.session?.elapsed, 180)
    }
    func testBackgroundGapDoesNotInventHeartRateOrZonePoints() throws {
        let w = try workout(); var t = tracker(w)
        t.receive(HeartSample(at: at(0), bpm: 175), workout: w)
        t.setBackground(true, at: at(0), workout: w)
        t.advance(to: at(600), workout: w)
        XCTAssertEqual(t.session?.elapsed, 600)
        XCTAssertEqual(t.session?.measuredSeconds, 5)
        XCTAssertEqual(t.session?.missingSeconds, 595)
        XCTAssertEqual(t.session?.points, 0)
        t.receive(HeartSample(at: at(600), bpm: 160, background: true), workout: w)
        t.advance(to: at(602), workout: w)
        XCTAssertEqual(t.session?.measuredSeconds, 7)
        XCTAssertEqual(t.session?.missingSeconds, 595)
    }
    func testDisconnectAndPoorContactImmediatelyEndPriorSample() throws {
        let w = try workout(); var t = tracker(w)
        t.receive(HeartSample(at: at(0), bpm: 160), workout: w)
        t.receive(HeartSample(at: at(2), bpm: nil, background: true), workout: w)
        t.receive(HeartSample(at: at(100), bpm: 175, background: true), workout: w)
        t.advance(to: at(103), workout: w)
        XCTAssertEqual(t.session?.highSeconds, 5)
        XCTAssertEqual(t.session?.missingSeconds, 98)
        XCTAssertEqual(t.session?.heartSamples?.count, 3)
    }
    func testPauseAndActivityChangesSplitAccountingAtExactTimestamps() throws {
        let w = try workout(); var t = tracker(w)
        t.setBackground(true, at: at(0), workout: w)
        t.select(.run, at: at(100), workout: w)
        t.pause(at: at(120), workout: w)
        t.receive(HeartSample(at: at(200), bpm: 175, background: true), workout: w)
        t.resume(at: at(300))
        t.advance(to: at(310), workout: w)
        XCTAssertEqual(t.session?.elapsed, 130)
        XCTAssertEqual(t.session?.activitySeconds["Bike"], 100)
        XCTAssertEqual(t.session?.activitySeconds["Run"], 30)
        XCTAssertEqual(t.session?.highSeconds, 0)
        XCTAssertEqual(t.session?.heartSamples?.count ?? 0, 0)
        let metSeconds: Double = 100 * 6 + 30 * 8
        let expected: Double = metSeconds * (3.5 * 75 / 200 / 60)
        XCTAssertEqual(try XCTUnwrap(t.session).estimatedCalories, expected, accuracy: 0.0001)
    }
    func testCheckpointRestoresBoardSessionSamplesAndNeverFillsLongHRGap() throws {
        let w = try workout(); var t = tracker(w)
        t.toggleStrength(at: at(0), workout: w)
        t.setBackground(true, at: at(0), workout: w)
        for second in 0...60 { t.receive(HeartSample(at: at(Double(second)), bpm: 160, background: true), workout: w) }
        let data = try JSONEncoder().encode(WorkoutCheckpoint(t))
        var restored = try JSONDecoder().decode(WorkoutCheckpoint.self, from: data).tracker
        restored.restore(at: at(1200), workout: w, background: true)
        XCTAssertEqual(restored.session?.elapsed, 1200)
        XCTAssertEqual(restored.board.stage(w), 1)
        XCTAssertEqual(restored.board.remaining(w), 840)
        XCTAssertEqual(restored.session?.measuredSeconds, 65)
        XCTAssertEqual(restored.session?.points, 1)
        XCTAssertEqual(restored.session?.heartSamples?.count, 61)
        XCTAssertNil(restored.latestHeartSample)
        restored.receive(HeartSample(at: at(1200), bpm: 175, background: true), workout: w)
        restored.advance(to: at(1201), workout: w)
        XCTAssertEqual(restored.session?.measuredSeconds, 66)
        XCTAssertEqual(restored.session?.elapsed, 1201)
    }
    func testDuplicateOrOutOfOrderEventsNeverRewindTheAccountingAnchor() throws {
        let w = try workout(); var t = tracker(w)
        t.advance(to: at(10), workout: w)
        t.receive(HeartSample(at: at(9), bpm: 175), workout: w)
        t.advance(to: at(8), workout: w)
        t.advance(to: at(20), workout: w)
        XCTAssertEqual(t.session?.elapsed, 20)
        XCTAssertEqual(t.session?.measuredSeconds, 0)
    }
    func testPausedCheckpointDoesNotCountTimeWhileAppWasAbsent() throws {
        let w = try workout(); var t = tracker(w)
        t.toggleStrength(at: at(0), workout: w)
        t.pause(at: at(30), workout: w)
        var restored = try JSONDecoder().decode(WorkoutCheckpoint.self, from: JSONEncoder().encode(WorkoutCheckpoint(t))).tracker
        restored.restore(at: at(900), workout: w, background: false)
        XCTAssertFalse(restored.running)
        XCTAssertEqual(restored.session?.elapsed, 30)
        XCTAssertEqual(restored.board.elapsed, 30)
        restored.resume(at: at(900))
        restored.advance(to: at(910), workout: w)
        XCTAssertEqual(restored.session?.elapsed, 40)
        XCTAssertEqual(restored.board.elapsed, 40)
    }
    func testLegacyHistoryAndCSVRemainReadable() throws {
        let old = Session(workout: "Legacy", zones: Zones(), weightKG: 75)
        let decoded = try JSONDecoder().decode(Session.self, from: JSONEncoder().encode(old))
        XCTAssertNil(decoded.heartSamples)
        let w = try workout(); var t = tracker(w)
        t.receive(HeartSample(at: at(0), bpm: 160, background: true), workout: w)
        let csv = HeartSamplesCSV.export(try XCTUnwrap(t.session))
        XCTAssertTrue(csv.contains(",160,true"))
        XCTAssertTrue(SessionCSV.export([try XCTUnwrap(t.session)]).contains("background_hr_seconds"))
    }
}
