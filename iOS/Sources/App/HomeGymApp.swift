import SwiftUI
import UniformTypeIdentifiers

final class GymAppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        // Recreate the central during a Bluetooth restoration launch, before any scene is shown.
        _ = GymModel.shared
        return true
    }
}
@main struct HomeGymApp: App {
    @UIApplicationDelegateAdaptor(GymAppDelegate.self) private var appDelegate
    @StateObject private var gym = GymModel.shared
    @Environment(\.scenePhase) private var phase
    var body: some Scene {
        WindowGroup { GymView(gym: gym).preferredColorScheme(.light)
            .onAppear { if phase == .active { gym.foreground() } }
            .onChange(of: phase) {
                if $0 == .background { gym.background() }
                else if $0 == .active { gym.foreground() }
            }
        }
    }
}

private let zoneColors: [Color] = [.gray, .blue, .green, .orange, .red]
private func clock(_ seconds: Double) -> String {
    let s = max(0, Int(ceil(seconds)))
    return s >= 3600 ? String(format: "%d:%02d:%02d", s / 3600, s / 60 % 60, s % 60) : String(format: "%02d:%02d", s / 60, s % 60)
}
struct GymView: View {
    @ObservedObject var gym: GymModel
    @State private var sheet: Panel?
    @State private var confirmFinish = false
    @State private var exerciseItem: ExerciseSelection?
    enum Panel: String, Identifiable { case strap, settings, history, airplay, library; var id: String { rawValue } }
    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width > geo.size.height
            VStack(spacing: wide ? 6 : 10) {
                HStack {
                    Text("HOME GYM").font(.system(wide ? .caption : .headline, design: .rounded)).tracking(3)
                    Spacer()
                    Button { sheet = .strap } label: {
                        if wide { Image(systemName: "heart") } else { Label("Chest strap", systemImage: "heart") }
                    }.accessibilityLabel("Chest strap")
                    Button { sheet = .library } label: { Image(systemName: "books.vertical") }.accessibilityLabel("Workout library")
                    Button { sheet = .airplay } label: { Image(systemName: "airplayvideo") }.accessibilityLabel("TV mirroring help")
                    Button { sheet = .history } label: { Image(systemName: "clock.arrow.circlepath") }.accessibilityLabel("History")
                    Button { sheet = .settings } label: { Image(systemName: "gearshape") }.accessibilityLabel("Settings")
                }.font(.subheadline)
                if wide {
                    HStack(spacing: 10) { landscapeBoard; landscapeDashboard.frame(width: max(150, geo.size.width * 0.23)) }
                } else {
                    ScrollView { VStack(spacing: 14) { whiteboard; dashboard } }
                }
                controls(wide: wide)
            }.padding(wide ? 8 : 18).background(Color.white).foregroundStyle(.black)
        }
        .sheet(item: $sheet) { panel in
            NavigationStack {
                Group {
                    switch panel {
                    case .strap: StrapView(monitor: gym.hr)
                    case .settings: SettingsView(gym: gym)
                    case .history: HistoryView(gym: gym)
                    case .airplay: AirPlayHelp()
                    case .library: LibraryView(gym: gym)
                    }
                }.toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { sheet = nil } } }
            }.preferredColorScheme(.light)
        }
        .sheet(item: $exerciseItem) { selection in
            NavigationStack {
                ExerciseDetail(library: gym.library, item: selection.item)
                    .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { exerciseItem = nil } } }
            }
        }
        .confirmationDialog("Finish and save this session?", isPresented: $confirmFinish, titleVisibility: .visible) {
            Button("Finish & save") { gym.finish() }
        }
    }
    private var strengthStatus: String {
        gym.board.complete(gym.workout) ? "Strength complete" : !gym.board.started ? "Strength not started" : gym.board.running && gym.running ? "Strength running" : "Strength paused"
    }
    private var strengthControls: some View {
        Group {
            Button(gym.board.running ? "Pause strength" : gym.board.started ? "Resume strength" : "Start strength") { gym.startPauseStrength() }
                .disabled(!gym.running || gym.board.complete(gym.workout))
            Button("Next block") { gym.skipBlock() }
                .disabled(!gym.running || !gym.board.running || gym.board.complete(gym.workout))
        }.buttonStyle(.bordered).font(.caption.bold())
    }
    private var landscapeBoard: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Button { sheet = .library } label: { Label(gym.workout.name, systemImage: "chevron.down") }
                    .disabled(gym.session != nil).lineLimit(1).minimumScaleFactor(0.8)
                Spacer(minLength: 4)
                Text(gym.board.isWarmUp(gym.workout) ? "WARM-UP" : "BLOCK \(gym.board.index(gym.workout) + 1) / \(gym.workout.blocks.count)").font(.caption.bold())
            }.font(.caption)
            Divider().overlay(.black)
            HStack {
                VStack(alignment: .leading, spacing: 0) {
                    Text(gym.board.complete(gym.workout) ? "Board complete!" : gym.board.isWarmUp(gym.workout) ? "Warm-up" : gym.workout.blocks[gym.board.index(gym.workout)].title)
                        .font(.custom("ChalkboardSE-Bold", size: 25)).lineLimit(1).minimumScaleFactor(0.7)
                    Text(strengthStatus).font(.system(size: 10)).accessibilityIdentifier("strength-status")
                }
                Spacer(minLength: 4)
                Text(clock(gym.board.remaining(gym.workout))).font(.system(size: 32, weight: .semibold, design: .monospaced)).accessibilityIdentifier("strength-countdown")
            }
            if gym.board.complete(gym.workout) {
                Text("Session still tracking. Finish when you're ready.").frame(maxHeight: .infinity)
            } else {
                GeometryReader { area in
                    let items = gym.boardItems
                    let rowHeight = area.size.height / CGFloat(max(1, items.count))
                    VStack(spacing: 0) {
                        ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                            Button { exerciseItem = ExerciseSelection(item: item) } label: {
                                HStack(spacing: 8) {
                                    Text(gym.library.exercise(item.exerciseId)?.name ?? item.exerciseId)
                                        .font(.custom("ChalkboardSE-Regular", size: 23)).lineLimit(2).minimumScaleFactor(0.7)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    Text(item.prescription.label).font(.custom("ChalkboardSE-Regular", size: 21))
                                        .lineLimit(2).minimumScaleFactor(0.7).frame(width: 70, alignment: .trailing)
                                    Text(item.resistance.rawValue).font(.custom("ChalkboardSE-Bold", size: 21)).frame(width: 30)
                                }.foregroundStyle(.black).frame(height: rowHeight).contentShape(Rectangle())
                                    .overlay(alignment: .bottom) { if index < items.count - 1 { Divider() } }
                            }.buttonStyle(.plain).accessibilityIdentifier("board-exercise-\(index)")
                        }
                    }
                }
            }
            Text("L: 4+ reps left · M: 2–3 · H: 1–2 · BW: bodyweight · tap for pictures & cues")
                .font(.system(size: 9)).lineLimit(1).minimumScaleFactor(0.7)
        }.padding(10).frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(.black, lineWidth: 2))
    }
    private var landscapeDashboard: some View {
        VStack(spacing: 6) {
            HeartTile(gym: gym, monitor: gym.hr, compact: true)
            HStack { metric("SESSION", clock(gym.session?.elapsed ?? 0)); metric("POINTS", String(gym.session?.points ?? 0)) }
            HStack { metric("EST. KCAL", String(format: "%.0f", gym.session?.estimatedCalories ?? 0)); metric("ACTIVITY", gym.activity.rawValue) }
            Text("1 point / minute at 159+ BPM\nCalories: activity MET estimate").font(.system(size: 9)).multilineTextAlignment(.center).foregroundStyle(.secondary)
            if gym.notice != "Repeat the circuit with good technique. Rest as needed; tap an exercise for instructions." {
                Text(gym.notice).font(.system(size: 10)).lineLimit(3).minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
        }
    }
    private var whiteboard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Button { sheet = .library } label: { Label(gym.workout.name, systemImage: "chevron.down") }
                .disabled(gym.session != nil)
                Spacer()
                Text(gym.board.isWarmUp(gym.workout) ? "WARM-UP · \(gym.workout.warmUp.durationSeconds / 60) MIN" : "\(gym.board.index(gym.workout) + 1) / \(gym.workout.blocks.count) · 15 MIN").font(.caption.bold())
            }
            Divider().overlay(.black)
            HStack(alignment: .firstTextBaseline) {
                Text(gym.board.complete(gym.workout) ? "Board complete!" : gym.board.isWarmUp(gym.workout) ? "Warm-up" : gym.workout.blocks[gym.board.index(gym.workout)].title)
                    .font(.custom("ChalkboardSE-Bold", size: 28)).minimumScaleFactor(0.6)
                Spacer()
                Text(clock(gym.board.remaining(gym.workout))).font(.system(size: 34, weight: .semibold, design: .monospaced)).minimumScaleFactor(0.6).accessibilityIdentifier("strength-countdown")
            }
            HStack { Text(strengthStatus).font(.caption).accessibilityIdentifier("strength-status"); Spacer(); strengthControls }
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    if gym.board.complete(gym.workout) {
                        Text("Keep moving, or finish when you're ready. Your session is still tracking.")
                    } else {
                        ForEach(Array(gym.boardItems.enumerated()), id: \.offset) { _, item in
                            Button { exerciseItem = ExerciseSelection(item: item) } label: {
                                HStack(alignment: .firstTextBaseline, spacing: 10) {
                                    Text(gym.library.exercise(item.exerciseId)?.name ?? item.exerciseId).frame(maxWidth: .infinity, alignment: .leading)
                                    Text(item.prescription.label).font(.custom("ChalkboardSE-Regular", size: 21))
                                    Text(item.resistance.rawValue).font(.custom("ChalkboardSE-Bold", size: 21)).frame(width: 36)
                                }.foregroundStyle(.black).contentShape(Rectangle())
                            }.buttonStyle(.plain)
                        }
                    }
                }.font(.custom("ChalkboardSE-Regular", size: 25)).padding(.vertical, 4)
            }
            Text("L: 4+ reps left · M: 2–3 · H: 1–2 · BW: bodyweight").font(.caption2)
            Text(gym.notice).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }.padding(16).frame(maxWidth: .infinity, minHeight: 220, maxHeight: .infinity, alignment: .topLeading)
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(.black, lineWidth: 2))
    }
    private var dashboard: some View {
        VStack(spacing: 10) {
            HeartTile(gym: gym, monitor: gym.hr)
            HStack {
                metric("SESSION", clock(gym.session?.elapsed ?? 0))
                metric("ZONE POINTS", String(gym.session?.points ?? 0))
            }
            HStack {
                metric("EST. KCAL", String(format: "%.0f", gym.session?.estimatedCalories ?? 0))
                metric("ACTIVITY", gym.activity.rawValue)
            }
            Text("1 point per accumulated minute at 159+ BPM").font(.caption2).multilineTextAlignment(.center)
            Text("Calories: fixed activity MET estimate, not measured from your strap.").font(.caption2).foregroundStyle(.secondary).multilineTextAlignment(.center)
            Spacer(minLength: 0)
        }
    }
    private func metric(_ label: String, _ value: String) -> some View {
        VStack(spacing: 3) { Text(label).font(.system(size: 10, weight: .semibold)); Text(value).accessibilityIdentifier(label == "SESSION" ? "session-elapsed" : "metric-\(label)").font(.system(size: 20, weight: .semibold, design: .rounded)).minimumScaleFactor(0.5).lineLimit(1) }.frame(maxWidth: .infinity)
    }
    private func controls(wide: Bool) -> some View {
        HStack(spacing: 10) {
            Menu {
                ForEach(Activity.allCases, id: \.self) { a in Button(a.rawValue) { gym.switchActivity(a) } }
            } label: { Label(gym.activity.rawValue, systemImage: "figure.run") }
            Spacer(minLength: 0)
            if wide { strengthControls }
            Button { gym.startPause() } label: {
                Label(gym.running ? "Pause session" : gym.session == nil ? "Start session" : "Resume session",
                      systemImage: gym.running ? "pause.fill" : "play.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 16)
                    .frame(minHeight: 44)
                    .background(Color.black, in: RoundedRectangle(cornerRadius: 10))
            }.buttonStyle(.plain)
            Button("Finish") { confirmFinish = true }.disabled(gym.session == nil)
        }.font(.subheadline).buttonStyle(.bordered).controlSize(.regular)
    }
}

struct HeartTile: View {
    @ObservedObject var gym: GymModel
    @ObservedObject var monitor: HeartRateMonitor
    var compact = false
    var body: some View {
        let bpm = gym.liveBPM
        let zones = gym.session?.zones ?? gym.zones
        let index = bpm.flatMap { zones.index($0) }
        VStack(spacing: 2) {
            Text(bpm.map { String($0) } ?? "—").font(.system(size: compact ? 44 : 55, weight: .bold, design: .rounded)).monospacedDigit()
            Text(index.map { Zones.names[$0].uppercased() + " · BPM" } ?? (bpm == nil ? "NO LIVE HR" : "BELOW GRAY · BPM")).font(.caption.bold())
            Text(monitor.status).font(.system(size: compact ? 9 : 11)).lineLimit(2).multilineTextAlignment(.center)
            if let bpm { Text("\(Int(Double(bpm) / Double(zones.maxHR) * 100))% of max \(zones.maxHR)").font(.caption2) }
        }.padding(compact ? 6 : 10).frame(maxWidth: .infinity).background((index.map { zoneColors[$0] } ?? .gray).opacity(0.22)).clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct StrapView: View {
    @ObservedObject var monitor: HeartRateMonitor
    var body: some View {
        List {
            Section("Bluetooth LE chest strap") {
                Text(monitor.status)
                Button("Scan for straps") { monitor.scan() }
                Button("Disconnect") { monitor.disconnect() }
                ForEach(monitor.devices, id: \.identifier) { device in
                    Button { monitor.connect(device) } label: {
                        VStack(alignment: .leading) { Text(device.name ?? "Heart rate sensor"); Text(String(device.identifier.uuidString.suffix(8))).font(.caption).foregroundStyle(.secondary) }
                    }
                }
            }
            Section("Before connecting") {
                Text("Wear and wake the strap. Close other apps using it if it allows only one connection. Select it here; standard service 180D and measurement 2A37 are required. ANT+ only straps are not supported.")
                Text("A reading expires after 5 seconds. Missing or poor-contact readings do not earn Zone Points. No real strap or TV testing has been verified by this prototype's author.")
            }
        }.navigationTitle("Chest strap")
    }
}

struct SettingsView: View {
    @ObservedObject var gym: GymModel
    @State private var zones = Zones()
    @State private var weight = 75.0
    @State private var saved = false
    var body: some View {
        Form {
            Section("Heart rate zones · lower bounds") {
                ForEach(0..<5, id: \.self) { i in
                    HStack { Text(Zones.names[i]); Spacer(); TextField("BPM", value: $zones.starts[i], format: .number).keyboardType(.numberPad).multilineTextAlignment(.trailing).frame(width: 80) }
                }
                HStack { Text("Max HR"); Spacer(); TextField("Max HR", value: $zones.maxHR, format: .number).keyboardType(.numberPad).multilineTextAlignment(.trailing) }
                Text("Each zone ends one BPM below the next zone. Below \(zones.starts[0]) is tracked separately. Zone Points always use 159+ BPM.").font(.caption)
                Button("Restore default zones") { zones = Zones() }
            }.disabled(gym.session != nil)
            Section("Calorie estimate") {
                HStack { Text("Weight (kg)"); Spacer(); TextField("kg", value: $weight, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing) }
                Text("Set your weight before starting. Estimate = MET × 3.5 × kg ÷ 200 × minutes. Strength 3.5 MET, run 8, bike 6. Includes resting energy; intensity is not measured.").font(.caption)
            }.disabled(gym.session != nil)
            Section {
                Button(saved ? "Saved" : "Save zones & weight") { gym.saveSettings(zones: zones, weight: weight); saved = true }.disabled(!zones.valid || !(20...300).contains(weight) || gym.session != nil)
                if !zones.valid { Text("Use increasing zone starts; max HR must be at least the red start and no more than 250.").foregroundStyle(.red) }
                if gym.session != nil { Text("Finish the current session to change zones or weight. Its settings are saved with its summary.") }
            }
            Section("Sound") {
                Toggle("Block transition chime", isOn: $gym.chimeEnabled)
                Button("Test chime") { gym.testChime() }
            }
        }.navigationTitle("Settings").onAppear { zones = gym.zones; weight = gym.weightKG }
    }
}

struct HistoryView: View {
    @ObservedObject var gym: GymModel
    @State private var exportURL: URL?
    @State private var error: String?
    var body: some View {
        List {
            Section {
                if gym.history.isEmpty { Text("Finish a session to save your first summary.") }
                Button("Prepare history CSV") {
                    do { exportURL = try gym.csv(); error = nil } catch { self.error = error.localizedDescription }
                }.disabled(gym.history.isEmpty)
                if let exportURL { ShareLink("Share CSV", item: exportURL) }
                if let error { Text(error).foregroundStyle(.red) }
                Text("Saved on this iPhone. Export before uninstalling. No account or cloud sync.").font(.caption)
            }
            ForEach(gym.history) { s in
                NavigationLink { SessionDetail(session: s) } label: {
                    VStack(alignment: .leading) {
                        Text(s.workout).font(.headline)
                        Text(s.started.formatted(date: .abbreviated, time: .shortened))
                        Text("\(clock(s.elapsed)) · \(s.points) points · \(Int(s.estimatedCalories)) estimated kcal").font(.caption)
                        if s.interrupted { Text("Recovered interrupted session").font(.caption).foregroundStyle(.orange) }
                    }
                }
            }
        }.navigationTitle("History & export")
    }
}
struct SessionDetail: View {
    let session: Session
    @State private var samplesURL: URL?
    @State private var exportError: String?
    var body: some View {
        List {
            Section("Session summary") {
                LabeledContent("Total active time", value: clock(session.elapsed))
                LabeledContent("Average HR", value: session.averageHR.map { String(format: "%.0f BPM", $0) } ?? "No readings")
                LabeledContent("Peak HR", value: session.peakHR == 0 ? "No readings" : "\(session.peakHR) BPM")
                LabeledContent("HR coverage", value: clock(session.measuredSeconds))
                LabeledContent("Missing HR", value: clock(session.missingSeconds))
                LabeledContent("Zone Points (159+)", value: String(session.points))
                LabeledContent("Time at 159+", value: clock(session.highSeconds))
                LabeledContent("Estimated kcal", value: String(format: "%.0f", session.estimatedCalories))
                Text("Activity-based MET estimate using \(Int(session.weightKG)) kg. Not a measured calorie burn.").font(.caption)
            }
            Section("Activity time") {
                ForEach(Activity.allCases, id: \.self) { a in LabeledContent(a.rawValue, value: clock(session.activitySeconds[a.rawValue, default: 0])) }
            }
            Section("Background recording") {
                LabeledContent("Time outside Home Gym", value: clock(session.backgroundElapsedSeconds ?? 0))
                LabeledContent("HR coverage outside Home Gym", value: clock(session.backgroundMeasuredSeconds ?? 0))
                LabeledContent("Saved HR observations", value: String(session.heartSamples?.count ?? 0))
                LabeledContent("Background HR observations", value: String(session.heartSamples?.filter { $0.background && $0.bpm != nil }.count ?? 0))
                Text("Observations use Bluetooth receipt timestamps. Missing readings never earn points. A connected strap does not by itself prove data coverage.").font(.caption)
                Button("Prepare HR samples CSV") {
                    do {
                        let url = FileManager.default.temporaryDirectory.appendingPathComponent("home-gym-hr-\(session.id.uuidString).csv")
                        try HeartSamplesCSV.export(session).write(to: url, atomically: true, encoding: .utf8)
                        samplesURL = url
                    } catch { exportError = error.localizedDescription }
                }.disabled(session.heartSamples == nil)
                if let samplesURL { ShareLink("Share HR samples CSV", item: samplesURL) }
                if let exportError { Text(exportError) }
            }
            Section("Time in each zone") {
                LabeledContent("Below \(session.zones.starts[0])", value: clock(session.belowZoneSeconds))
                ForEach(0..<5, id: \.self) { i in
                    LabeledContent("\(Zones.names[i]) · \(session.zones.starts[i])\(i < 4 ? "–\(session.zones.starts[i + 1] - 1)" : "+")", value: clock(session.zoneSeconds[i]))
                }
            }
        }.navigationTitle(session.workout)
    }
}
struct AirPlayHelp: View {
    var body: some View {
        List {
            Text("1. Connect the iPhone and AirPlay-compatible TV or Apple TV to the same Wi-Fi network.")
            Text("2. Open Control Center → Screen Mirroring → choose your TV. Enter its code if asked.")
            Text("3. Turn off Portrait Orientation Lock, return here and rotate the phone sideways.")
            Text("An active session continues when you switch apps or lock the phone. Keep Home Gym visible to show its whiteboard on the TV. Bluetooth data gaps are reported, not filled with assumed heart rate.")
            Text("This mirrors the entire iPhone screen, including menus. Chime routing and TV layout need testing on your equipment. If mirroring fails, check the TV supports AirPlay, not just the Apple TV streaming app.")
        }.navigationTitle("Show on your TV")
    }
}
