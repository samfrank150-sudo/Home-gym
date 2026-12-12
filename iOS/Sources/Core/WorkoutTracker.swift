import Foundation

/// Receipt time is explicit: standard 2A37 packets do not contain a wall-clock timestamp.
/// A nil BPM records a disconnect, invalid packet or poor skin contact.
public struct HeartSample: Codable, Equatable {
    public let at: Date
    public let bpm: Int?
    public let background: Bool
    public init(at: Date, bpm: Int?, background: Bool = false) {
        self.at = at; self.bpm = bpm; self.background = background
    }
}

/// One serial, timestamp-driven accounting path for UI ticks, BLE events and restoration.
/// A foreground Timer is only a display refresh; it is not the source of workout time.
public struct WorkoutTracker: Codable {
    public var session: Session?
    public var board = BoardClock()
    public private(set) var activity = Activity.strength
    public private(set) var running = false
    public private(set) var lastAccountedAt: Date?
    public private(set) var latestHeartSample: HeartSample?
    public private(set) var inBackground = false
    public init() {}
    public mutating func begin(_ value: Session, at: Date) {
        session = value; board = BoardClock(); resume(at: at)
    }
    public mutating func resume(at: Date) {
        guard session != nil, !running else { return }
        running = true; lastAccountedAt = at
    }
    public mutating func advance(to now: Date, workout: LibraryWorkout) {
        guard running, let from = lastAccountedAt, now >= from else { return }
        session?.add(from: from, to: now, activity: activity, bpm: latestHeartSample?.bpm,
                     sampleAt: latestHeartSample?.at, background: inBackground)
        board.add(seconds: now.timeIntervalSince(from), activity: activity, sessionRunning: true)
        if board.complete(workout) { board.pause() }
        lastAccountedAt = now
    }
    public mutating func receive(_ sample: HeartSample, workout: LibraryWorkout) {
        guard sample.at >= (lastAccountedAt ?? .distantPast), sample.at >= (latestHeartSample?.at ?? .distantPast) else { return }
        // Account the PREVIOUS reading up to this event before replacing it.
        advance(to: sample.at, workout: workout)
        latestHeartSample = sample
        if running {
            if session?.heartSamples == nil { session?.heartSamples = [] }
            session?.heartSamples?.append(sample)
        }
    }
    public mutating func pause(at: Date, workout: LibraryWorkout) {
        advance(to: at, workout: workout); running = false; lastAccountedAt = nil
    }
    public mutating func setBackground(_ value: Bool, at: Date, workout: LibraryWorkout) {
        advance(to: at, workout: workout); inBackground = value
    }
    public mutating func select(_ next: Activity, at: Date, workout: LibraryWorkout) {
        advance(to: at, workout: workout); activity = next
        if next != .strength { board.pause() }
    }
    public mutating func toggleStrength(at: Date, workout: LibraryWorkout) {
        guard running else { return }; advance(to: at, workout: workout)
        guard !board.complete(workout) else { return }
        if board.running { board.pause() } else { activity = .strength; board.start() }
    }
    public mutating func skip(at: Date, workout: LibraryWorkout) {
        guard running, board.running, activity == .strength else { return }
        advance(to: at, workout: workout); board.advance(workout)
        if board.complete(workout) { board.pause() }
    }
    /// Relaunch time counts, but a reading from before termination must never bridge an HR gap.
    public mutating func restore(at: Date, workout: LibraryWorkout, background: Bool) {
        advance(to: at, workout: workout); latestHeartSample = nil; inBackground = background
    }
    public mutating func clear() {
        session = nil; board = BoardClock(); running = false; lastAccountedAt = nil
    }
}

public struct WorkoutCheckpoint: Codable {
    public let schemaVersion: Int
    public let tracker: WorkoutTracker
    public init(_ tracker: WorkoutTracker) { schemaVersion = 1; self.tracker = tracker }
}

public enum HeartSamplesCSV {
    public static func export(_ session: Session) -> String {
        let iso = ISO8601DateFormatter(); iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let rows = (session.heartSamples ?? []).map {
            "\(iso.string(from: $0.at)),\($0.bpm.map(String.init) ?? ""),\($0.background)"
        }
        return (["received_utc,bpm,received_in_background"] + rows).joined(separator: "\n") + "\n"
    }
}
