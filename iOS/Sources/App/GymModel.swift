import Foundation
import Combine
import UIKit
import AVFoundation

final class GymModel: ObservableObject {
    @Published var library: WorkoutLibrary
    @Published var workout: LibraryWorkout
    static let shared = GymModel()
    @Published private var tracker = WorkoutTracker()
    var activity: Activity { tracker.activity }
    var board: BoardClock { get { tracker.board } set { tracker.board = newValue } }
    var session: Session? { tracker.session }
    var running: Bool { tracker.running }
    @Published var history: [Session] = []
    @Published var zones = Zones()
    @Published var weightKG = 75.0
    @Published var notice = "Repeat the circuit with good technique. Rest as needed; tap an exercise for instructions."
    @Published var chimeEnabled = true
    let hr = HeartRateMonitor()
    private var timer: AnyCancellable?
    private var player: AVAudioPlayer?
    private var saveElapsed = 0.0
    private var recoveryBlocked = false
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
            try FileManager.default.setAttributes([.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication], ofItemAtPath: directory.path)
            for url in [historyURL, recoveryURL, libraryURL] where FileManager.default.fileExists(atPath: url.path) {
                try FileManager.default.setAttributes([.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication], ofItemAtPath: url.path)
            }
            if FileManager.default.fileExists(atPath: historyURL.path) { history = try JSONDecoder().decode([Session].self, from: Data(contentsOf: historyURL)) }

        } catch { recoveryBlocked = true; notice = "History could not be loaded: \(error.localizedDescription). Existing files were kept." }
        if FileManager.default.fileExists(atPath: libraryURL.path) {
            do { let saved = try WorkoutLibrary.decode(Data(contentsOf: libraryURL)); library = saved; workout = saved.workouts[0] }
            catch { notice = "Saved library could not be read. Showing the bundled library; saved file was kept. \(error.localizedDescription)" }
        }
        if let selectedId = defaults.string(forKey: "selectedWorkoutId"), let selected = library.workouts.first(where: { $0.id == selectedId }) { workout = selected }
        if let d = defaults.data(forKey: "zones"), let z = try? JSONDecoder().decode(Zones.self, from: d), z.valid { zones = z }
        let w = defaults.double(forKey: "weightKG"); if (20...300).contains(w) { weightKG = w }
        restoreCheckpoint()
        hr.onSample = { [weak self] sample in
            guard let self else { return }
            let old = self.board.stage(self.workout)
            self.tracker.receive(sample, workout: self.workout)
            if self.board.stage(self.workout) != old && UIApplication.shared.applicationState == .active { self.chime() }
            // Commit each BLE observation while backgrounded, before yielding to iOS.
            if self.running && UIApplication.shared.applicationState != .active { self.checkpoint() }
        }
        hr.setWorkoutActive(running)
        hr.prepareForRestoration()
        timer = Timer.publish(every: 0.25, on: .main, in: .common).autoconnect().sink { [weak self] _ in
            if UIApplication.shared.applicationState == .active { self?.tick() }
        }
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
        guard !recoveryBlocked else { notice = "Saved session could not be recovered. Its checkpoint is preserved; restart the app after unlocking the phone."; return }
        if running { pause(); return }
        let now = Date()
        if session == nil {
            var value = Session(workout: workout.name, zones: zones, weightKG: weightKG)
            value.started = now; value.workoutId = workout.id; value.programId = library.program.id; value.programWeek = workout.programWeek
            tracker.begin(value, at: now)
        } else { tracker.resume(at: now) }
        UIApplication.shared.isIdleTimerDisabled = true
        hr.setWorkoutActive(true)
        checkpoint()
    }
    func pause() {
        tracker.pause(at: Date(), workout: workout)
        hr.setWorkoutActive(false); UIApplication.shared.isIdleTimerDisabled = false; checkpoint()
    }
    func background() {
        tracker.setBackground(true, at: Date(), workout: workout)
        hr.prepareForBackground()
        UIApplication.shared.isIdleTimerDisabled = false
        checkpoint()
    }
    func foreground() {
        tracker.setBackground(false, at: Date(), workout: workout)
        UIApplication.shared.isIdleTimerDisabled = running
        if running { checkpoint() }
    }
    func switchActivity(_ next: Activity) {
        tracker.select(next, at: Date(), workout: workout); checkpoint()
    }
    func startPauseStrength() {
        tracker.toggleStrength(at: Date(), workout: workout); checkpoint()
    }
    func tick() {
        let old = board.stage(workout)
        tracker.advance(to: Date(), workout: workout)
        if board.stage(workout) != old && UIApplication.shared.applicationState == .active { chime() }
        if let last = tracker.lastAccountedAt {
            let elapsed = last.timeIntervalSince1970
            if elapsed - saveElapsed >= 5 { checkpoint(); saveElapsed = elapsed }
        }
    }
    func skipBlock() {
        guard running, board.running, !board.complete(workout) else { return }
        tracker.skip(at: Date(), workout: workout); chime(); checkpoint()
    }
    private func restoreCheckpoint() {
        guard !recoveryBlocked else { return }
        guard FileManager.default.fileExists(atPath: recoveryURL.path) else { return }
        do {
            let data = try Data(contentsOf: recoveryURL)
            if let checkpoint = try? JSONDecoder().decode(WorkoutCheckpoint.self, from: data) {
                guard checkpoint.schemaVersion == 1, let value = checkpoint.tracker.session,
                      let savedWorkout = library.workouts.first(where: { $0.id == value.workoutId }) else {
                    throw LibraryError.invalid("Saved workout is unavailable; checkpoint kept.")
                }
                if history.contains(where: { $0.id == value.id }) {
                    try FileManager.default.removeItem(at: recoveryURL); return
                }
                workout = savedWorkout; tracker = checkpoint.tracker
                tracker.restore(at: Date(), workout: workout, background: UIApplication.shared.applicationState != .active)
                notice = "Session restored. Missing heart-rate intervals are shown as gaps."
            } else {
                // Older versions only saved a summary, not a running clock or board.
                var recovered = try JSONDecoder().decode(Session.self, from: data)
                recovered.interrupted = true
                if !history.contains(where: { $0.id == recovered.id }) { history.insert(recovered, at: 0); try persistHistory() }
                try FileManager.default.removeItem(at: recoveryURL)
                notice = "Older interrupted session recovered in History."
            }
        } catch { recoveryBlocked = true; notice = "Session recovery failed; existing checkpoint kept. \(error.localizedDescription)" }
    }
    func finish() {
        pause(); guard let value = session else { return }
        // Keep the in-progress session if persistence fails so Finish can retry.
        let old = history
        if !history.contains(where: { $0.id == value.id }) { history.insert(value, at: 0) }
        do {
            try persistHistory()
            if FileManager.default.fileExists(atPath: recoveryURL.path) { try FileManager.default.removeItem(at: recoveryURL) }
            tracker.clear(); notice = "Session saved · open History for your summary."
        } catch { history = old; notice = "Could not save session: \(error.localizedDescription). Try Finish again." }
    }
    func saveSettings(zones: Zones, weight: Double) {
        guard zones.valid, (20...300).contains(weight), session == nil else { return }
        self.zones = zones; weightKG = weight
        defaults.set(try? JSONEncoder().encode(zones), forKey: "zones"); defaults.set(weight, forKey: "weightKG")
    }
    private func persistHistory() throws { try JSONEncoder().encode(history).write(to: historyURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication]) }
    private func checkpoint() {
        guard session != nil else { return }
        do { try JSONEncoder().encode(WorkoutCheckpoint(tracker)).write(to: recoveryURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication]) }
        catch { notice = "Session checkpoint failed: \(error.localizedDescription). Export after finishing." }
    }
    private func chime() {
        guard chimeEnabled else { return }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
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
