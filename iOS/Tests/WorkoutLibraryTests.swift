import XCTest
@testable import GymCore

final class WorkoutLibraryTests: XCTestCase {
    private func data(_ name: String = "foundation-six-weeks") throws -> Data {
        let url = try XCTUnwrap(Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Fixtures"))
        return try Data(contentsOf: url)
    }
    private func changed(_ change: (inout [String: Any]) -> Void) throws -> Data {
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: data()) as? [String: Any])
        change(&object); return try JSONSerialization.data(withJSONObject: object)
    }
    func testCompleteProgramAndEveryReference() throws {
        let l = try WorkoutLibrary.decode(data())
        XCTAssertEqual(l.workouts.count, 36)
        XCTAssertEqual(l.workouts.filter { !$0.isOptional }.count, 24)
        for w in l.workouts {
            XCTAssertEqual(w.strengthDurationSeconds, w.blocks.reduce(0) { $0 + $1.durationSeconds })
            XCTAssertEqual(w.blocks.count, w.category.blockCount)
            for b in w.blocks { XCTAssertEqual(b.exercises.count, 4) }
        }
        XCTAssertEqual(l.workouts.filter { $0.programWeek <= 2 }.flatMap(\.blocks).flatMap(\.exercises).filter { $0.resistance == .heavy }.count, 0)
        XCTAssertTrue(l.workouts.filter { $0.programWeek >= 5 }.flatMap(\.blocks).flatMap(\.exercises).contains { $0.resistance == .heavy })
        XCTAssertEqual(try WorkoutLibrary.decode(data("library-example")).workouts.count, 1)
    }
    func testRejectsUnknownKeysReferencesVersionsAndDuplicates() throws {
        XCTAssertThrowsError(try WorkoutLibrary.decode(changed { $0["schemaVersion"] = 2 }))
        XCTAssertThrowsError(try WorkoutLibrary.decode(changed { $0["typo"] = 1 }))
        XCTAssertThrowsError(try WorkoutLibrary.decode(changed {
            var e = $0["exercises"] as! [[String: Any]]; e[0]["description"] = NSNull(); $0["exercises"] = e
        }))
        XCTAssertThrowsError(try WorkoutLibrary.decode(changed {
            var e = $0["exercises"] as! [[String: Any]]; e[0]["id"] = e[1]["id"]; $0["exercises"] = e
        }))
        XCTAssertThrowsError(try WorkoutLibrary.decode(changed {
            var e = $0["exercises"] as! [[String: Any]]; e[0]["alternativeIds"] = ["missing-exercise"]; $0["exercises"] = e
        }))
        XCTAssertThrowsError(try WorkoutLibrary.decode(changed {
            var e = $0["exercises"] as! [[String: Any]]; e[0]["demonstration"] = ["type":"video", "url":"javascript:alert(1)"]; $0["exercises"] = e
        }))
    }
    func testRejectsInvalidDurationAndIncompleteProgram() throws {
        var library = try WorkoutLibrary.decode(data())
        library.workouts[0].blocks[0].durationSeconds = 60
        XCTAssertThrowsError(try library.validate())
        library = try WorkoutLibrary.decode(data()); library.workouts[0].warmUp.durationSeconds = 0
        XCTAssertThrowsError(try library.validate())
        library = try WorkoutLibrary.decode(data()); library.workouts.removeFirst()
        XCTAssertThrowsError(try library.validate())
        library = try WorkoutLibrary.decode(data()); library.workouts[0].blocks[0].exercises[0].exerciseId = "missing"
        XCTAssertThrowsError(try library.validate())
    }
    func testWarmUpAndStrengthBoundariesCatchUpAndSkip() throws {
        let w = try WorkoutLibrary.decode(data()).workouts[0]
        var clock = BoardClock()
        XCTAssertTrue(clock.isWarmUp(w)); XCTAssertEqual(clock.remaining(w), 240)
        clock.elapsed = 239; XCTAssertEqual(clock.stage(w), -1)
        clock.elapsed = 240; XCTAssertEqual(clock.stage(w), 0); XCTAssertEqual(clock.remaining(w), 900)
        clock.elapsed = 1140; XCTAssertEqual(clock.stage(w), 1); XCTAssertEqual(clock.remaining(w), 900)
        clock.elapsed = 2040; XCTAssertTrue(clock.complete(w)); XCTAssertEqual(clock.remaining(w), 0)
        clock = BoardClock(); clock.advance(w); XCTAssertEqual(clock.elapsed, 240)
        clock.advance(w); XCTAssertEqual(clock.elapsed, 1140)
        clock.advance(w); XCTAssertEqual(clock.elapsed, 2040)
        clock.advance(w); XCTAssertEqual(clock.elapsed, 2040)
    }
    func testLegacySessionWithoutNewLibraryFieldsStillLoads() throws {
        let s = Session(workout: "Legacy", zones: Zones(), weightKG: 75)
        let d = try JSONEncoder().encode(s)
        let old = try JSONDecoder().decode(Session.self, from: d)
        XCTAssertNil(old.workoutId); XCTAssertNil(old.programId)
        XCTAssertEqual(old.workout, "Legacy")
    }
    func testBikeFirstAndExplicitStrengthStartHaveIndependentClocks() throws {
        let workout = try WorkoutLibrary.decode(data()).workouts[0]
        var board = BoardClock()
        var session = Session(workout: workout.name, zones: Zones(), weightKG: 75)
        let start = Date(timeIntervalSince1970: 0)
        func add(_ seconds: Double, _ activity: Activity) {
            let from = start.addingTimeInterval(session.elapsed)
            session.add(from: from, to: from.addingTimeInterval(seconds), activity: activity, bpm: nil, sampleAt: nil)
            board.add(seconds: seconds, activity: activity, sessionRunning: true)
        }
        // A bike warm-up longer than a strength block must not advance the board.
        add(1200, .bike)
        XCTAssertEqual(session.elapsed, 1200)
        XCTAssertEqual(session.activitySeconds["Bike"], 1200)
        XCTAssertEqual(board.elapsed, 0)
        XCTAssertEqual(board.remaining(workout), 240)
        XCTAssertFalse(board.started)
        // Selecting Strength alone still does not start the board.
        add(10, .strength)
        XCTAssertEqual(board.elapsed, 0)
        board.start()
        add(240, .strength)
        XCTAssertEqual(board.stage(workout), 0)
        XCTAssertEqual(board.remaining(workout), 900)
        add(900, .strength)
        XCTAssertEqual(board.stage(workout), 1)
        // Pausing strength leaves the session collecting activity time.
        board.pause()
        let elapsed = board.elapsed
        add(120, .strength)
        XCTAssertEqual(board.elapsed, elapsed)
        XCTAssertEqual(session.elapsed, 2470)
        // Cardio cannot advance even an armed board; resume retains its position.
        board.start()
        add(300, .run)
        XCTAssertEqual(board.elapsed, elapsed)
        board.add(seconds: 100, activity: .strength, sessionRunning: false)
        XCTAssertEqual(board.elapsed, elapsed)
        add(15, .strength)
        XCTAssertEqual(board.remaining(workout), 885)
        XCTAssertEqual(session.activitySeconds["Run"], 300)
        XCTAssertEqual(session.elapsed, 2785)
    }
}
