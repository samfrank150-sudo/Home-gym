import SwiftUI
import UniformTypeIdentifiers

struct ExerciseSelection: Identifiable {
    let id = UUID()
    let item: ExerciseItem
}
struct ExerciseDetail: View {
    let library: WorkoutLibrary
    let item: ExerciseItem
    var isAlternative = false
    var body: some View {
        if let e = library.exercise(item.exerciseId) {
            List {
                Section {
                    Text(e.description)
                }
                ExercisePictureSection(exercise: e)
                Section {
                    if isAlternative {
                        Text("Alternative technique only. Choose appropriate reps and comfortable resistance for this movement; the original prescription does not carry over.").fontWeight(.semibold)
                    } else {
                        LabeledContent("Prescription", value: item.prescription.label)
                        LabeledContent("Resistance", value: item.resistance.rawValue)
                        if let modification = item.modification { Text(modification).fontWeight(.semibold) }
                    }
                    LabeledContent("Equipment", value: e.equipment.map { $0.rawValue.replacingOccurrences(of: "_", with: " ") }.joined(separator: ", "))
                    LabeledContent("Muscles", value: e.primaryMuscles.joined(separator: ", "))
                    LabeledContent("Movement", value: e.movement.rawValue.capitalized)
                }
                Section("How to do it") {
                    ForEach(Array(e.instructions.enumerated()), id: \.offset) { i, step in Text("\(i + 1). \(step)") }
                }
                Section("Form cues") { ForEach(e.formCues, id: \.self) { Text($0) } }
                Section("Safety & comfort") { ForEach(e.safety, id: \.self) { Text($0) } }
                if !e.alternativeIds.isEmpty {
                    Section("Alternatives · check instructions before substituting") {
                        ForEach(e.alternativeIds, id: \.self) { id in
                            NavigationLink(library.exercise(id)?.name ?? id) {
                                ExerciseDetail(library: library, item: ExerciseItem(exerciseId: id, prescription: item.prescription, resistance: .bodyweight, modification: nil), isAlternative: true)
                            }
                        }
                    }
                }
                if let d = e.demonstration, let url = URL(string: d.url) {
                    Section("Optional demonstration") { Link("Open \(d.type) in browser", destination: url) }
                }
            }.navigationTitle(e.name).navigationBarTitleDisplayMode(.inline)
        } else { Text("Exercise not found.") }
    }
}

struct LibraryView: View {
    @ObservedObject var gym: GymModel
    @Environment(\.dismiss) private var dismiss
    @State private var week = 1
    @State private var category = "all"
    @State private var importing = false
    @State private var pending: WorkoutLibrary?
    @State private var confirmImport = false
    @State private var error: String?
    @State private var exported: URL?
    @State private var confirmRestore = false
    var matches: [LibraryWorkout] {
        gym.library.workouts.filter { $0.programWeek == week && (category == "all" || $0.category.rawValue == category) }
            .sorted { ($0.suggestedDay, $0.isOptional ? 1 : 0, $0.id) < ($1.suggestedDay, $1.isOptional ? 1 : 0, $1.id) }
    }
    var body: some View {
        List {
            Section {
                Text(gym.library.program.name).font(.headline)
                DisclosureGroup("Program & progression notes") { Text(gym.library.program.notes).font(.subheadline) }
                Picker("Week", selection: $week) { ForEach(1...6, id: \.self) { Text("\($0)").tag($0) } }.pickerStyle(.segmented)
                Picker("Category", selection: $category) {
                    Text("All").tag("all")
                    ForEach(WorkoutCategory.allCases, id: \.rawValue) { Text($0.label).tag($0.rawValue) }
                }
                if gym.session != nil { Text("Finish your current session before selecting or importing a different workout.").font(.caption) }
            }
            Section("Suggested order · spread sessions across the week") {
                if matches.isEmpty { Text("No workouts match this week/category.") }
                ForEach(matches) { workout in
                    NavigationLink {
                        WorkoutPreview(gym: gym, workout: workout, select: { gym.choose(workout); dismiss() })
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(workout.name).font(.headline)
                            Text("Day \(workout.suggestedDay)\(workout.isOptional ? " · Optional" : "") · \(workout.strengthDurationSeconds / 60) min strength + \(workout.warmUp.durationSeconds / 60) min warm-up").font(.caption)
                        }
                    }
                }
            }
            Section("Library files") {
                Button("Import library JSON") { importing = true }.disabled(gym.session != nil)
                Button("Export current library") {
                    do { exported = try gym.libraryExport(); error = nil } catch { self.error = error.localizedDescription }
                }
                if let exported { ShareLink("Share library JSON", item: exported) }
                Button("Restore previous library") { confirmRestore = true }.disabled(gym.session != nil)
                if let error { Text(error).foregroundStyle(.red) }
            }
        }.navigationTitle("Workout library")
            .onAppear { week = gym.workout.programWeek }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
                do { pending = try gym.readLibrary(at: result.get()); confirmImport = true; error = nil }
                catch { self.error = error.localizedDescription }
            }
            .confirmationDialog(pending.map { "Replace library with \($0.program.name)? \($0.workouts.count) workouts, \($0.exercises.count) exercises. Your history will be kept." } ?? "Replace library?", isPresented: $confirmImport, titleVisibility: .visible) {
                Button("Replace library") {
                    guard let candidate = pending else { return }
                    do { try gym.installLibrary(candidate); week = gym.workout.programWeek; exported = nil; error = nil }
                    catch { self.error = error.localizedDescription }
                    pending = nil
                }
                Button("Cancel", role: .cancel) { pending = nil }
            }
            .confirmationDialog("Restore the library saved before the last import? History will be kept.", isPresented: $confirmRestore, titleVisibility: .visible) {
                Button("Restore library") {
                    do { try gym.restorePreviousLibrary(); week = gym.workout.programWeek; exported = nil; error = nil }
                    catch { self.error = error.localizedDescription }
                }
            }
    }
}

struct WorkoutPreview: View {
    @ObservedObject var gym: GymModel
    let workout: LibraryWorkout
    let select: () -> Void
    var body: some View {
        List {
            Section {
                Text("\(workout.strengthDurationSeconds / 60) minutes strength + \(workout.warmUp.durationSeconds / 60) minutes warm-up")
                Text(workout.notes)
                Button("Use this workout", action: select).disabled(gym.session != nil)
            }
            Section("Warm-up · \(workout.warmUp.durationSeconds / 60) minutes") { items(workout.warmUp.exercises) }
            ForEach(Array(workout.blocks.enumerated()), id: \.element.id) { i, block in
                Section("Block \(i + 1) · \(block.title) · 15 minutes") { items(block.exercises) }
            }
        }.navigationTitle(workout.name).navigationBarTitleDisplayMode(.inline)
    }
    private func items(_ items: [ExerciseItem]) -> some View {
        ForEach(Array(items.enumerated()), id: \.offset) { _, item in
            NavigationLink { ExerciseDetail(library: gym.library, item: item) } label: {
                VStack(alignment: .leading) {
                    Text(gym.library.exercise(item.exerciseId)?.name ?? item.exerciseId)
                    Text("\(item.prescription.label) · \(item.resistance.rawValue)").font(.caption)
                    if let m = item.modification { Text(m).font(.caption).foregroundStyle(.secondary) }
                }
            }
        }
    }
}
