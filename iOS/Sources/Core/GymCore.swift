import Foundation

public enum Activity: String, Codable, CaseIterable { case strength = "Strength", run = "Run", bike = "Bike"
    public var met: Double { switch self { case .strength: return 3.5; case .run: return 8; case .bike: return 6 } }
}
public struct Zones: Codable, Equatable {
    public var starts = [95, 115, 134, 159, 174]
    public var maxHR = 189
    public init() {}
    public var valid: Bool { starts.count == 5 && starts[0] > 0 && zip(starts, starts.dropFirst()).allSatisfy { $0 < $1 } && maxHR >= (starts.last ?? 0) && maxHR <= 250 }
    public func index(_ bpm: Int) -> Int? { starts.indices.last { bpm >= starts[$0] } }
    public static let names = ["Gray", "Blue", "Green", "Orange", "Red"]
}
public struct HeartMeasurement: Equatable {
    public let bpm: Int
    public let contact: Bool?
    public static func parse(_ data: Data) -> Self? {
        let b = Array(data)
        guard b.count >= 2 else { return nil }
        let wide = b[0] & 1 != 0
        var cursor = wide ? 3 : 2
        guard b.count >= cursor else { return nil }
        let bpm = wide ? Int(b[1]) | Int(b[2]) << 8 : Int(b[1])
        if b[0] & 8 != 0 { cursor += 2 }
        guard b.count >= cursor else { return nil }
        if b[0] & 16 != 0 { guard b.count >= cursor + 2, (b.count - cursor).isMultiple(of: 2) else { return nil } }
        guard bpm > 0, bpm <= 300 else { return nil }
        return Self(bpm: bpm, contact: b[0] & 4 == 0 ? nil : b[0] & 2 != 0)
    }
}
public struct Block: Identifiable {
    public let title: String
    public let lines: [String]
    public var id: String { title }
}
public struct Workout: Identifiable {
    public let name: String
    public let blocks: [Block]
    public var id: String { name }
    public static let samples: [Workout] = [
        Workout(name: "Upper body", blocks: [
            Block(title: "Push + pull", lines: ["10 dumbbell floor presses", "12 bent-over rows", "8 shoulder presses", "Repeat at your own pace"]),
            Block(title: "Arms + core", lines: ["12 biceps curls", "12 triceps extensions", "10 dead bugs / side", "Rest as needed · repeat"]),
            Block(title: "Upper finisher", lines: ["8 incline push-ups", "12 reverse flyes", "30 sec plank", "Controlled reps · repeat"])]),
        Workout(name: "Lower body", blocks: [
            Block(title: "Squat + hinge", lines: ["12 goblet squats", "10 Romanian deadlifts", "12 calf raises", "Rest as needed · repeat"]),
            Block(title: "Single leg + core", lines: ["8 reverse lunges / side", "12 glute bridges", "10 bird dogs / side", "Controlled reps · repeat"]),
            Block(title: "Lower finisher", lines: ["10 step-ups / side", "12 sumo squats", "30 sec side plank / side", "Rest as needed · repeat"])]),
        Workout(name: "Full body", blocks: [
            Block(title: "Full body A", lines: ["10 goblet squats", "10 floor presses", "12 bent-over rows", "Rest as needed · repeat"]),
            Block(title: "Full body B", lines: ["10 Romanian deadlifts", "8 shoulder presses", "10 dead bugs / side", "Controlled reps · repeat"]),
            Block(title: "Full body finisher", lines: ["8 reverse lunges / side", "8 incline push-ups", "30 sec plank", "Rest as needed · repeat"])])
    ]
}
public struct Session: Codable, Identifiable {
    public var id = UUID()
    public var started = Date()
    public var workout: String
    public var zones: Zones
    public var weightKG: Double
    public var elapsed: Double = 0
    public var activitySeconds: [String: Double] = [:]
    public var zoneSeconds = [Double](repeating: 0, count: 5)
    public var belowZoneSeconds: Double = 0
    public var measuredSeconds: Double = 0
    public var hrIntegral: Double = 0
    public var peakHR: Int = 0
    public var highSeconds: Double = 0
    public var estimatedCalories: Double = 0
    public var interrupted = false
    public init(workout: String, zones: Zones, weightKG: Double) { self.workout = workout; self.zones = zones; self.weightKG = weightKG }
    public var averageHR: Double? { measuredSeconds > 0 ? hrIntegral / measuredSeconds : nil }
    public var points: Int { Int(highSeconds / 60) }
    public var missingSeconds: Double { max(0, elapsed - measuredSeconds) }
    // A sample is held for at most five seconds. Account only the overlap with
    // its validity window; a delayed tick must never fill a gap with stale HR.
    public mutating func add(from: Date, to: Date, activity: Activity, bpm: Int?, sampleAt: Date?) {
        let dt = max(0, to.timeIntervalSince(from))
        elapsed += dt
        activitySeconds[activity.rawValue, default: 0] += dt
        estimatedCalories += activity.met * 3.5 * weightKG / 200 * dt / 60
        guard let bpm, let sampleAt else { return }
        let seconds = max(0, min(to.timeIntervalSince1970, sampleAt.timeIntervalSince1970 + 5) - max(from.timeIntervalSince1970, sampleAt.timeIntervalSince1970))
        guard seconds > 0 else { return }
        measuredSeconds += seconds
        hrIntegral += Double(bpm) * seconds
        peakHR = max(peakHR, bpm)
        if let z = zones.index(bpm) { zoneSeconds[z] += seconds } else { belowZoneSeconds += seconds }
        if bpm >= 159 { highSeconds += seconds }
    }
}
public struct BoardClock {
    public var elapsed: Double = 0
    public let blockSeconds: Double = 900
    public init() {}
    public func index(count: Int) -> Int { min(max(0, count - 1), Int(elapsed / blockSeconds)) }
    public func complete(count: Int) -> Bool { elapsed >= Double(count) * blockSeconds }
    public func remaining(count: Int) -> Double { complete(count: count) ? 0 : blockSeconds - elapsed.truncatingRemainder(dividingBy: blockSeconds) }
}
public enum SessionCSV {
    static func cell(_ s: String) -> String { "\"" + s.replacingOccurrences(of: "\"", with: "\"\"") + "\"" }
    public static func export(_ sessions: [Session]) -> String {
        let header = "id,started_utc,workout,elapsed_seconds,strength_seconds,run_seconds,bike_seconds,average_hr,peak_hr,hr_measured_seconds,hr_missing_seconds,below_gray_seconds,gray_seconds,blue_seconds,green_seconds,orange_seconds,red_seconds,seconds_at_159_plus,zone_points,estimated_kcal,weight_kg,zone_lower_bounds,max_hr,interrupted"
        let iso = ISO8601DateFormatter()
        var rows = [header]
        for s in sessions {
            var values = [s.id.uuidString, iso.string(from: s.started), s.workout, String(s.elapsed)]
            for a in Activity.allCases { values.append(String(s.activitySeconds[a.rawValue, default: 0])) }
            values.append(s.averageHR.map { String($0) } ?? "")
            values.append(contentsOf: [String(s.peakHR), String(s.measuredSeconds), String(s.missingSeconds), String(s.belowZoneSeconds)])
            values.append(contentsOf: s.zoneSeconds.map { String($0) })
            values.append(contentsOf: [String(s.highSeconds), String(s.points), String(s.estimatedCalories), String(s.weightKG)])
            values.append(s.zones.starts.map { String($0) }.joined(separator: ";"))
            values.append(contentsOf: [String(s.zones.maxHR), String(s.interrupted)])
            rows.append(values.map(cell).joined(separator: ","))
        }
        return rows.joined(separator: "\r\n") + "\r\n"
    }
}
