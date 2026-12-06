import Foundation

public enum WorkoutCategory: String, Codable, CaseIterable {
    case upperBody = "upper_body", lowerBody = "lower_body", fullBody = "full_body", supplementalCore = "supplemental_core"
    public var label: String { switch self { case .upperBody: return "Upper body"; case .lowerBody: return "Lower body"; case .fullBody: return "Full body"; case .supplementalCore: return "Supplemental core" } }
    public var blockCount: Int { switch self { case .upperBody, .lowerBody: return 2; case .fullBody: return 4; case .supplementalCore: return 1 } }
}
public enum Resistance: String, Codable { case light = "L", medium = "M", heavy = "H", bodyweight = "BW" }
public enum PrescriptionUnit: String, Codable { case reps, seconds, steps }
public enum Equipment: String, Codable { case dumbbells, bench, resistanceBand = "resistance_band", trx, heavyBag = "heavy_bag", bodyweight }
public enum Movement: String, Codable { case squat, hinge, push, pull, carry, lunge, core, balance, mobility, boxing }
public struct Prescription: Codable, Equatable {
    public var quantity: Int
    public var unit: PrescriptionUnit
    public var perSide: Bool
    public var label: String { "\(quantity)\(unit == .reps ? "" : unit == .seconds ? " sec" : " steps")\(perSide ? "/side" : "")" }
}
public struct ExerciseItem: Codable {
    public var exerciseId: String
    public var prescription: Prescription
    public var resistance: Resistance
    public var modification: String?
}
public struct Demonstration: Codable {
    public var type: String
    public var url: String
}
public struct Exercise: Codable, Identifiable {
    public var id: String
    public var name: String
    public var equipment: [Equipment]
    public var primaryMuscles: [String]
    public var movement: Movement
    public var description: String
    public var instructions: [String]
    public var formCues: [String]
    public var safety: [String]
    public var alternativeIds: [String]
    public var demonstration: Demonstration?
}
public struct WorkoutBlock: Codable, Identifiable {
    public var id: String
    public var title: String
    public var durationSeconds: Int
    public var exercises: [ExerciseItem]
}
public struct WarmUp: Codable {
    public var durationSeconds: Int
    public var exercises: [ExerciseItem]
}
public struct LibraryWorkout: Codable, Identifiable {
    public var id: String
    public var name: String
    public var category: WorkoutCategory
    public var programWeek: Int
    public var suggestedDay: Int
    public var isOptional: Bool
    public var strengthDurationSeconds: Int
    public var warmUp: WarmUp
    public var blocks: [WorkoutBlock]
    public var notes: String
}
public struct Program: Codable {
    public var id: String
    public var name: String
    public var weeks: Int
    public var isExample: Bool
    public var notes: String
}
public enum LibraryError: LocalizedError {
    case invalid(String)
    public var errorDescription: String? { switch self { case .invalid(let s): return s } }
}
public struct WorkoutLibrary: Codable {
    public var schemaVersion: Int
    public var program: Program
    public var exercises: [Exercise]
    public var workouts: [LibraryWorkout]
    public func exercise(_ id: String) -> Exercise? { exercises.first { $0.id == id } }
    public static func decode(_ data: Data) throws -> Self {
        guard data.count <= 2_000_000 else { throw LibraryError.invalid("Library must be smaller than 2 MB.") }
        try checkKeys(JSONSerialization.jsonObject(with: data), kind: "root")
        let value: Self
        do { value = try JSONDecoder().decode(Self.self, from: data) }
        catch { throw LibraryError.invalid("JSON fields or types do not match library schema version 1: \(error.localizedDescription)") }
        try value.validate(); return value
    }
    public func validate() throws {
        func require(_ condition: Bool, _ message: String) throws { if !condition { throw LibraryError.invalid(message) } }
        func text(_ s: String, _ max: Int = 400) -> Bool { !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && s.count <= max }
        func id(_ s: String) -> Bool { s.range(of: "^[a-z0-9][a-z0-9_-]{0,63}$", options: .regularExpression) != nil }
        func texts(_ a: [String], maxCount: Int, maxLength: Int) -> Bool { (1...maxCount).contains(a.count) && a.allSatisfy { text($0, maxLength) } }
        try require(schemaVersion == 1 && program.weeks == 6, "Use schemaVersion 1 and program.weeks 6.")
        try require(id(program.id) && text(program.name, 100) && text(program.notes, 4000), "Invalid program ID, name or notes.")
        try require((1...250).contains(exercises.count) && (1...120).contains(workouts.count), "Use 1–250 exercises and 1–120 workouts.")
        let ids = Set(exercises.map(\.id))
        try require(ids.count == exercises.count, "Exercise IDs must be unique.")
        try require(Set(workouts.map(\.id)).count == workouts.count, "Workout IDs must be unique.")
        for e in exercises {
            try require(id(e.id) && text(e.name, 100) && text(e.description, 500), "Invalid text for exercise \(e.id).")
            try require((1...6).contains(e.equipment.count) && Set(e.equipment).count == e.equipment.count, "Invalid equipment for \(e.id).")
            try require(texts(e.primaryMuscles, maxCount: 8, maxLength: 60) && texts(e.instructions, maxCount: 12, maxLength: 400) && texts(e.formCues, maxCount: 8, maxLength: 200) && texts(e.safety, maxCount: 8, maxLength: 400), "Missing or overlong instructions, cues or safety for \(e.id).")
            try require(e.alternativeIds.count <= 4 && Set(e.alternativeIds).count == e.alternativeIds.count && e.alternativeIds.allSatisfy { ids.contains($0) && $0 != e.id }, "Alternative exercise reference is invalid for \(e.id).")
            if let d = e.demonstration {
                try require(["image", "video"].contains(d.type) && d.url.count <= 2048 && URL(string: d.url)?.scheme == "https" && URL(string: d.url)?.host != nil, "Demonstrations must use a valid HTTPS image/video link.")
            }
        }
        func items(_ items: [ExerciseItem], label: String) throws {
            try require((1...8).contains(items.count), "\(label) needs 1–8 exercises.")
            for item in items {
                try require(ids.contains(item.exerciseId), "Unknown exercise ID \(item.exerciseId) in \(label).")
                try require((1...600).contains(item.prescription.quantity), "Prescription must be 1–600 in \(label).")
                if let m = item.modification { try require(text(m, 500), "Modification must be 1–500 characters.") }
            }
        }
        for w in workouts {
            try require(id(w.id) && text(w.name, 100) && text(w.notes, 2000), "Invalid workout text for \(w.id).")
            try require((1...6).contains(w.programWeek) && (1...5).contains(w.suggestedDay), "Week must be 1–6 and suggested day 1–5.")
            try require(w.blocks.count == w.category.blockCount && w.strengthDurationSeconds == w.blocks.count * 900, "\(w.id): Upper/Lower require 2 blocks, Full 4, Core 1; each block is 900 seconds.")
            try require((180...300).contains(w.warmUp.durationSeconds), "\(w.id): separate warm-up must be 180–300 seconds.")
            try items(w.warmUp.exercises, label: "\(w.id) warm-up")
            try require(Set(w.blocks.map(\.id)).count == w.blocks.count, "Block IDs must be unique within \(w.id).")
            for block in w.blocks {
                try require(id(block.id) && text(block.title, 100) && block.durationSeconds == 900, "Invalid block in \(w.id).")
                try items(block.exercises, label: "\(w.id)/\(block.id)")
            }
        }
        // JSON Schema checks shape; these cross-record checks also enforce the plan.
        if !program.isExample {
            for week in 1...6 {
                for day in 1...4 {
                    let expected: WorkoutCategory = day == 2 ? .lowerBody : day == 4 ? .fullBody : .upperBody
                    let matches = workouts.filter { $0.programWeek == week && $0.suggestedDay == day && !$0.isOptional && $0.category == expected }
                    try require(matches.count == 1, "Week \(week) requires exactly one primary workout for day \(day) (\(expected.rawValue)).")
                }
                try require(workouts.contains { $0.programWeek == week && $0.category == .supplementalCore }, "Week \(week) needs a supplemental core workout.")
            }
        }
    }
    private static func checkKeys(_ object: Any, kind: String) throws {
        guard let d = object as? [String: Any] else { throw LibraryError.invalid("Expected an object at \(kind).") }
        let fields: [String: Set<String>] = [
            "root": ["schemaVersion", "program", "exercises", "workouts"],
            "program": ["id", "name", "weeks", "isExample", "notes"],
            "exercise": ["id", "name", "equipment", "primaryMuscles", "movement", "description", "instructions", "formCues", "safety", "alternativeIds", "demonstration"],
            "workout": ["id", "name", "category", "programWeek", "suggestedDay", "isOptional", "strengthDurationSeconds", "warmUp", "blocks", "notes"],
            "warmUp": ["durationSeconds", "exercises"], "block": ["id", "title", "durationSeconds", "exercises"],
            "item": ["exerciseId", "prescription", "resistance", "modification"],
            "prescription": ["quantity", "unit", "perSide"], "demonstration": ["type", "url"]
        ]
        for (key, value) in d {
            guard fields[kind]?.contains(key) == true, !(value is NSNull) else { throw LibraryError.invalid("Unknown or null field \(kind).\(key). Omit unused optional fields.") }
            if ["program", "warmUp", "prescription", "demonstration"].contains(key) { try checkKeys(value, kind: key) }
            if key == "blocks", let a = value as? [Any] { for v in a { try checkKeys(v, kind: "block") } }
            if key == "workouts", let a = value as? [Any] { for v in a { try checkKeys(v, kind: "workout") } }
            if key == "exercises", let a = value as? [Any] { for v in a { try checkKeys(v, kind: kind == "root" ? "exercise" : "item") } }
        }
    }
}

public extension BoardClock {
    func isWarmUp(_ workout: LibraryWorkout) -> Bool { elapsed < Double(workout.warmUp.durationSeconds) }
    func strengthElapsed(_ workout: LibraryWorkout) -> Double { max(0, elapsed - Double(workout.warmUp.durationSeconds)) }
    func index(_ workout: LibraryWorkout) -> Int { min(workout.blocks.count - 1, Int(strengthElapsed(workout) / 900)) }
    func complete(_ workout: LibraryWorkout) -> Bool { strengthElapsed(workout) >= Double(workout.strengthDurationSeconds) }
    func remaining(_ workout: LibraryWorkout) -> Double {
        if isWarmUp(workout) { return Double(workout.warmUp.durationSeconds) - elapsed }
        return complete(workout) ? 0 : 900 - strengthElapsed(workout).truncatingRemainder(dividingBy: 900)
    }
    func stage(_ workout: LibraryWorkout) -> Int { isWarmUp(workout) ? -1 : complete(workout) ? workout.blocks.count : index(workout) }
    mutating func advance(_ workout: LibraryWorkout) {
        guard !complete(workout) else { return }
        elapsed = isWarmUp(workout) ? Double(workout.warmUp.durationSeconds) : Double(workout.warmUp.durationSeconds + (index(workout) + 1) * 900)
    }
}
