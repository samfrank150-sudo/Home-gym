import Foundation
import Combine
import UIKit
import AVFoundation

final class GymModel: ObservableObject {
    @Published var library: WorkoutLibrary
    @Published var workout: LibraryWorkout
    @Published var activity = Activity.strength
    @Published var board = BoardClock()
    @Published var session: Session?
    @Published var running = false
    @Published var history: [Session] = []
    @Published var zones = Zones()
    @Published var weightKG = 75.0
    @Published var notice = "Repeat the circuit with good technique. Rest as needed; tap an exercise for instructions."
    @Published var chimeEnabled = true
    let hr = HeartRateMonitor()
    private var last: Date?
    private var timer: AnyCancellable?
    private var player: AVAudioPlayer?
    private var saveElapsed = 0.0
    private let defaults = UserDefaults.standard
    private let directory: URL
    private var historyURL: URL { directory.appendingPathComponent("history.json") }
    private var recoveryURL: URL { directory.appendingPathComponent("in-progress.json") }
    private var libraryURL: URL { directory.appendingPathComponent("library.json") }
    var liveBPM: Int? {
        guard let at = hr.sampleAt, Date().timeIntervalSince(at) <= 5 else { return nil }; return hr.bpm
    }
    init() {
        do {
            guard let url = Bundle.main.url(forResource: "foundation-six-weeks", withExtension: "json") else { throw LibraryError.invalid("Bundled strength library is missing.") }
            let initial = try WorkoutLibrary.decode(Data(contentsOf: url))
            library = initial; workout = initial.workouts[0]
        } catch { fatalError("Invalid bundled workout library: \(error)") }
        directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("HomeGym")
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            if FileManager.default.fileExists(atPath: historyURL.path) { history = try JSONDecoder().decode([Session].self, from: Data(contentsOf: historyURL)) }
            if FileManager.default.fileExists(atPath: recoveryURL.path) {
                var recovered = try JSONDecoder().decode(Session.self, from: Data(contentsOf: recoveryURL))
                recovered.interrupted = true
                if !history.contains(where: { $0.id == recovered.id }) { history.insert(recovered, at: 0); try persistHistory() }
                try FileManager.default.removeItem(at: recoveryURL)
                notice = "Recovered an interrupted session in History. Time after the last checkpoint was not counted."
            }
        } catch { notice = "History could not be loaded: \(error.localizedDescription). Existing files were kept." }
        if FileManager.default.fileExists(atPath: libraryURL.path) {
            do { let saved = try WorkoutLibrary.decode(Data(contentsOf: libraryURL)); library = saved; workout = saved.workouts[0] }
            catch { notice = "Saved library could not be read. Showing the bundled library; saved file was kept. \(error.localizedDescription)" }
        }
        if let selectedId = defaults.string(forKey: "selectedWorkoutId"), let selected = library.workouts.first(where: { $0.id == selectedId }) { workout = selected }
        if let d = defaults.data(forKey: "zones"), let z = try? JSONDecoder().decode(Zones.self, from: d), z.valid { zones = z }
        let w = defaults.double(forKey: "weightKG"); if (20...300).contains(w) { weightKG = w }
        hr.onChange = { [weak self] in self?.tick() }
        timer = Timer.publish(every: 0.25, on: .main, in: .common).autoconnect().sink { [weak self] _ in self?.tick() }
    }
    func choose(_ w: LibraryWorkout) {
        guard session == nil else { return }; workout = w; board = BoardClock()
        defaults.set(w.id, forKey: "selectedWorkoutId")
    }
    var boardItems: [ExerciseItem] { board.isWarmUp(workout) ? workout.warmUp.exercises : workout.blocks[board.index(workout)].exercises }
    func readLibrary(at url: URL) throws -> WorkoutLibrary {
        let access = url.startAccessingSecurityScopedResource(); defer { if access { url.stopAccessingSecurityScopedResource() } }
        let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
        guard size <= 2_000_000 else { throw LibraryError.invalid("Library must be smaller than 2 MB.") }
        return try WorkoutLibrary.decode(Data(contentsOf: url))
    }
    func installLibrary(_ value: WorkoutLibrary) throws {
        guard session == nil else { throw LibraryError.invalid("Finish your current session before replacing the library.") }
        try value.validate()
        let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(library).write(to: directory.appendingPathComponent("library.previous.json"), options: .atomic)
        try encoder.encode(value).write(to: libraryURL, options: .atomic)
        library = value; workout = value.workouts[0]; board = BoardClock()
        defaults.set(workout.id, forKey: "selectedWorkoutId")
        notice = "Imported \(value.workouts.count) workouts. Previous library saved locally; history is unchanged."
    }
    func libraryExport() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("home-gym-library.json")
        let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(library).write(to: url, options: .atomic); return url
    }
    func restorePreviousLibrary() throws {
        guard session == nil else { throw LibraryError.invalid("Finish your current session first.") }
        let previous = try WorkoutLibrary.decode(Data(contentsOf: directory.appendingPathComponent("library.previous.json")))
        try installLibrary(previous)
    }
    func startPause() {
        if running { pause(); return }
        if session == nil {
            session = Session(workout: workout.name, zones: zones, weightKG: weightKG)
            session?.workoutId = workout.id; session?.programId = library.program.id; session?.programWeek = workout.programWeek
            board = BoardClock()
        }
        running = true; last = Date(); UIApplication.shared.isIdleTimerDisabled = true
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        checkpoint()
    }
    func pause() { tick(); running = false; last = nil; UIApplication.shared.isIdleTimerDisabled = false; checkpoint() }
    func background() {
        guard running else { return }; pause(); notice = "Paused when the app left the screen. Resume to continue. Keep Home Gym visible while mirroring."
    }
    func switchActivity(_ next: Activity) {
        tick(); activity = next
        if next != .strength { board.pause() }
    }
    func startPauseStrength() {
        guard running, !board.complete(workout) else { return }
        tick()
        if board.running { board.pause() }
        else { activity = .strength; board.start() }
    }
    func tick() {
        guard running, let from = last else { return }
        let now = Date(); last = now
        session?.add(from: from, to: now, activity: activity, bpm: hr.bpm, sampleAt: hr.sampleAt)
        let old = board.stage(workout)
        board.add(seconds: now.timeIntervalSince(from), activity: activity, sessionRunning: running)
        if board.stage(workout) != old { chime() }
        if board.complete(workout) { board.pause() }
        saveElapsed += max(0, now.timeIntervalSince(from)); if saveElapsed >= 5 { checkpoint(); saveElapsed = 0 }
    }
    func skipBlock() {
        guard running, board.running, activity == .strength, !board.complete(workout) else { return }
        tick(); board.advance(workout); chime()
        if board.complete(workout) { board.pause() }
    }
    func finish() {
        pause(); guard let value = session else { return }
        // Keep the in-progress session if persistence fails so Finish can retry.
        let old = history
        if !history.contains(where: { $0.id == value.id }) { history.insert(value, at: 0) }
        do {
            try persistHistory()
            if FileManager.default.fileExists(atPath: recoveryURL.path) { try FileManager.default.removeItem(at: recoveryURL) }
            session = nil; board = BoardClock(); notice = "Session saved · open History for your summary."
        } catch { history = old; notice = "Could not save session: \(error.localizedDescription). Try Finish again." }
    }
    func saveSettings(zones: Zones, weight: Double) {
        guard zones.valid, (20...300).contains(weight), session == nil else { return }
        self.zones = zones; weightKG = weight
        defaults.set(try? JSONEncoder().encode(zones), forKey: "zones"); defaults.set(weight, forKey: "weightKG")
    }
    private func persistHistory() throws { try JSONEncoder().encode(history).write(to: historyURL, options: .atomic) }
    private func checkpoint() {
        guard let session else { return }
        do { try JSONEncoder().encode(session).write(to: recoveryURL, options: .atomic) }
        catch { notice = "Session checkpoint failed: \(error.localizedDescription). Export after finishing." }
    }
    private func chime() {
        guard chimeEnabled else { return }
        // Generate a short PCM bell locally; no downloaded sounds or system IDs.
        let rate = 22050, count = 11025
        var pcm = Data()
        func u16(_ v: UInt16) { var n = v.littleEndian; withUnsafeBytes(of: &n) { pcm.append(contentsOf: $0) } }
        func u32(_ v: UInt32) { var n = v.littleEndian; withUnsafeBytes(of: &n) { pcm.append(contentsOf: $0) } }
        pcm.append(contentsOf: Array("RIFF".utf8)); u32(UInt32(36 + count * 2)); pcm.append(contentsOf: Array("WAVEfmt ".utf8)); u32(16); u16(1); u16(1); u32(UInt32(rate)); u32(UInt32(rate * 2)); u16(2); u16(16); pcm.append(contentsOf: Array("data".utf8)); u32(UInt32(count * 2))
        for i in 0..<count {
            let t = Double(i) / Double(rate)
            let sample = Int16(sin(2 * Double.pi * 880 * t) * exp(-8 * t) * 14000)
            u16(UInt16(bitPattern: sample))
        }
        do { player = try AVAudioPlayer(data: pcm, fileTypeHint: AVFileType.wav.rawValue); player?.play() }
        catch { notice = "Chime unavailable. Watch the block timer for transitions." }
    }
    func testChime() {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true); chime()
    }
    func csv() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("home-gym-history.csv")
        try SessionCSV.export(history).write(to: url, atomically: true, encoding: .utf8); return url
    }
}
