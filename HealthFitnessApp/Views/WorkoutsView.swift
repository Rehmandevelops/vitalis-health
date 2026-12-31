// WorkoutsView.swift — workout library, detail, player with set
// checklist and rest timer, and a custom workout builder.

import SwiftUI

struct WorkoutsView: View {
    @Environment(HealthStore.self) private var store
    var embedded: Bool = false
    @State private var showCustom = false
    @State private var focusFilter = "All"

    private var focuses: [String] {
        ["All"] + Array(Set(store.allWorkouts.map { $0.focus })).sorted()
    }
    private var workouts: [WorkoutTemplate] {
        focusFilter == "All" ? store.allWorkouts
            : store.allWorkouts.filter { $0.focus == focusFilter }
    }

    var body: some View {
        Group {
            if embedded {
                content
            } else {
                NavigationStack { content }
            }
        }
    }

    private var content: some View {
        ScrollView {
            VStack(spacing: 16) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(focuses, id: \.self) { focus in
                            Button(focus) {
                                withAnimation(.easeInOut(duration: 0.25)) {
                                    focusFilter = focus
                                }
                            }
                            .buttonStyle(.bordered)
                            .tint(focusFilter == focus ? Palette.pine : .gray)
                        }
                    }
                }
                ForEach(Array(workouts.enumerated()), id: \.element.id) { index, workout in
                    NavigationLink {
                        WorkoutDetailView(workout: workout)
                    } label: {
                        Card {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(workout.name)
                                        .font(.headline)
                                        .foregroundStyle(.primary)
                                    Spacer()
                                    if workout.isCustom {
                                        Text("Custom")
                                            .font(.caption.weight(.bold))
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 3)
                                            .background(Capsule()
                                                .fill(Palette.amber.opacity(0.3)))
                                    }
                                    CentredSymbol(symbol: "chevron.right",
                                                  size: 13, weight: .bold,
                                                  frameSize: 22)
                                        .foregroundStyle(.secondary)
                                }
                                Text(workout.summary)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.leading)
                                LazyVGrid(columns: [GridItem(.flexible(), alignment: .leading),
                                                    GridItem(.flexible(), alignment: .leading)],
                                          alignment: .leading, spacing: 6) {
                                    IconTextLabel(title: workout.focus,
                                                  symbol: "figure.arms.open",
                                                  iconSize: 12, iconFrame: 20,
                                                  spacing: 6)
                                    IconTextLabel(title: "\(workout.minutes) min",
                                                  symbol: "clock",
                                                  iconSize: 12, iconFrame: 20,
                                                  spacing: 6)
                                    IconTextLabel(title: workout.level,
                                                  symbol: "chart.bar.fill",
                                                  iconSize: 12, iconFrame: 20,
                                                  spacing: 6)
                                    IconTextLabel(
                                        title: "\(workout.exercises.count) exercises",
                                        symbol: "list.bullet",
                                        iconSize: 12, iconFrame: 20,
                                        spacing: 6)
                                }
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Palette.moss)
                                .lineLimit(1)
                                PulseDivider()
                            }
                        }
                    }
                    .buttonStyle(.pressable)
                    .cardEntrance(index)
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
                Button {
                    showCustom = true
                } label: {
                    HStack(alignment: .center, spacing: 7) {
                        CircularIconBadge(symbol: "plus", diameter: 22,
                                          iconSize: 11, weight: .bold,
                                          foreground: Palette.pine,
                                          background: .white)
                        Text("Create custom workout")
                    }
                    .frame(maxWidth: .infinity, minHeight: 28,
                           alignment: .center)
                }
                .buttonStyle(.borderedProminent)
                .tint(Palette.pine)
                if store.data.isSampleData { SampleBadge() }
            }
            .padding()
        }
        .background(DawnBackground())
        .navigationTitle("Workouts")
        .sheet(isPresented: $showCustom) {
            NavigationStack { CustomWorkoutView() }
                .sheetPolish(detents: [.medium, .large])
        }
    }
}

struct WorkoutDetailView: View {
    var workout: WorkoutTemplate

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Card {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(workout.name).font(.title2.weight(.bold))
                        Text(workout.summary).foregroundStyle(.secondary)
                        LazyVGrid(columns: [GridItem(.flexible(), alignment: .leading),
                                            GridItem(.flexible(), alignment: .leading)],
                                  alignment: .leading, spacing: 6) {
                            IconTextLabel(title: workout.focus,
                                          symbol: "figure.arms.open",
                                          iconSize: 14, iconFrame: 22,
                                          spacing: 6)
                            IconTextLabel(title: "\(workout.minutes) min",
                                          symbol: "clock",
                                          iconSize: 14, iconFrame: 22,
                                          spacing: 6)
                            IconTextLabel(title: workout.level,
                                          symbol: "chart.bar.fill",
                                          iconSize: 14, iconFrame: 22,
                                          spacing: 6)
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Palette.moss)
                        .lineLimit(1)
                        PulseDivider()
                        NavigationLink {
                            WorkoutPlayerView(workout: workout)
                        } label: {
                            HStack(alignment: .center, spacing: 7) {
                                CentredSymbol(symbol: "play.fill", size: 14,
                                              weight: .bold, frameSize: 22)
                                Text("Start workout")
                            }
                            .frame(maxWidth: .infinity, minHeight: 28,
                                   alignment: .center)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Palette.pine)
                        .controlSize(.large)
                    }
                }
                ForEach(Array(workout.exercises.enumerated()), id: \.element.id) { index, exercise in
                    Card {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(exercise.name).font(.headline)
                                Text("\(exercise.muscle) - rest \(exercise.restSeconds)s")
                                    .font(.subheadline).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("\(exercise.sets) x \(exercise.reps)")
                                .font(.subheadline.weight(.bold))
                                .stableNumericText()
                                .foregroundStyle(Palette.moss)
                                .lineLimit(1)
                                .frame(minWidth: 92, alignment: .trailing)
                                .layoutPriority(1)
                        }
                    }
                    .cardEntrance(index + 1)
                }
                DisclaimerText()
            }
            .padding()
        }
        .background(DawnBackground())
        .navigationTitle(workout.focus)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct WorkoutPlayerView: View {
    @Environment(HealthStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var workout: WorkoutTemplate

    @State private var exerciseIndex = 0
    @State private var completedSets: Set<String> = []
    @State private var elapsedSeconds = 0
    @State private var restRemaining: Int?
    @State private var running = true
    @State private var finished = false

    private var exercise: Exercise? {
        workout.exercises.indices.contains(exerciseIndex)
            ? workout.exercises[exerciseIndex] : nil
    }
    private var totalSets: Int { workout.exercises.reduce(0) { $0 + $1.sets } }
    private var timeLabel: String {
        String(format: "%d:%02d", elapsedSeconds / 60, elapsedSeconds % 60)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Card {
                    VStack(spacing: 8) {
                        Text(timeLabel)
                            .font(.system(size: 52, weight: .bold, design: .rounded))
                            .stableNumericText()
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                            .frame(minWidth: 170, alignment: .center)
                        PulseLine(amplitude: running ? 1.2 : 0.4)
                            .animation(reduceMotion ? nil
                                       : .easeInOut(duration: 0.5), value: running)
                            .stroke(Palette.lime, style: StrokeStyle(
                                lineWidth: 3, lineCap: .round, lineJoin: .round))
                            .frame(height: 40)
                        Text("\(completedSets.count) of \(totalSets) sets done")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                        HStack(spacing: 12) {
                            Button(running ? "Pause" : "Resume") { running.toggle() }
                                .buttonStyle(.bordered)
                            Button("Finish workout") { finish() }
                                .buttonStyle(.borderedProminent)
                                .tint(Palette.pine)
                        }
                    }
                }
                if let rest = restRemaining {
                    Card {
                        HStack {
                            IconTextLabel(title: "Rest", symbol: "timer",
                                          iconSize: 16, iconFrame: 24,
                                          spacing: 7)
                                .font(.headline)
                            Spacer()
                            Text("\(rest)s")
                                .font(.title2.weight(.bold))
                                .stableNumericText()
                                .foregroundStyle(Palette.amber)
                                .lineLimit(1)
                                .frame(minWidth: 64, alignment: .trailing)
                            Button("Skip") {
                                withAnimation(reduceMotion ? nil
                                              : .easeInOut(duration: 0.3)) {
                                    restRemaining = nil
                                }
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
                if let exercise {
                    Card {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Exercise \(exerciseIndex + 1) of \(workout.exercises.count)")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Palette.moss)
                            Text(exercise.name).font(.title3.weight(.bold))
                            Text("\(exercise.muscle) - \(exercise.sets) sets - \(exercise.reps)")
                                .foregroundStyle(.secondary)
                            ForEach(0..<exercise.sets, id: \.self) { setIndex in
                                let key = "\(exercise.id.uuidString)-\(setIndex)"
                                Button {
                                    toggleSet(key: key, rest: exercise.restSeconds)
                                } label: {
                                    HStack(spacing: 10) {
                                        CentredSymbol(
                                            symbol: completedSets.contains(key)
                                                ? "checkmark.circle.fill" : "circle",
                                            size: 21, frameSize: 28)
                                            .foregroundStyle(completedSets.contains(key)
                                                             ? Palette.moss : .secondary)
                                        Text("Set \(setIndex + 1) - \(exercise.reps)")
                                            .foregroundStyle(.primary)
                                        Spacer()
                                    }
                                    .padding(.vertical, 6)
                                }
                                .buttonStyle(.pressable)
                                .accessibilityLabel(
                                    "Set \(setIndex + 1), \(exercise.reps)"
                                    + (completedSets.contains(key) ? ", done" : ""))
                            }
                            HStack {
                                Button("Previous") {
                                    withAnimation(reduceMotion ? nil
                                                  : .easeInOut(duration: 0.3)) {
                                        exerciseIndex = max(0, exerciseIndex - 1)
                                    }
                                }
                                .buttonStyle(.bordered)
                                .disabled(exerciseIndex == 0)
                                Spacer()
                                Button(exerciseIndex == workout.exercises.count - 1
                                       ? "Last exercise" : "Next exercise") {
                                    withAnimation(reduceMotion ? nil
                                                  : .easeInOut(duration: 0.3)) {
                                        exerciseIndex = min(
                                            workout.exercises.count - 1,
                                            exerciseIndex + 1)
                                    }
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(Palette.pine)
                                .disabled(exerciseIndex == workout.exercises.count - 1)
                            }
                        }
                    }
                    .id(exercise.id)
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .move(edge: .trailing)),
                        removal: .opacity.combined(with: .move(edge: .leading))))
                }
            }
            .padding()
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.3),
                       value: restRemaining == nil)
        }
        .background(DawnBackground())
        .navigationTitle(workout.name)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                if running && !finished {
                    elapsedSeconds += 1
                    if let rest = restRemaining {
                        restRemaining = rest > 1 ? rest - 1 : nil
                    }
                }
            }
        }
        .alert("Workout saved", isPresented: $finished) {
            Button("Done") { dismiss() }
        } message: {
            Text("\(workout.name) logged with \(completedSets.count) of "
                 + "\(totalSets) sets in \(timeLabel).")
        }
    }

    private func toggleSet(key: String, rest: Int) {
        withAnimation(reduceMotion ? nil : .spring(response: 0.4,
                                                   dampingFraction: 0.8)) {
            if completedSets.contains(key) {
                completedSets.remove(key)
            } else {
                completedSets.insert(key)
                restRemaining = rest
            }
        }
    }

    private func finish() {
        guard !finished else { return }
        let minutes = max(1, elapsedSeconds / 60)
        let session = WorkoutSession(
            date: Date(), workoutName: workout.name, focus: workout.focus,
            minutes: minutes,
            estimatedKcal: HealthLogic.workoutKcal(
                minutes: minutes, weightKg: store.profile.weightKg),
            completedSets: completedSets.count, totalSets: totalSets)
        store.logSession(session)
        running = false
        finished = true
    }
}

struct CustomWorkoutView: View {
    @Environment(HealthStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var focus = "Full body"
    @State private var minutes = 30
    @State private var exerciseName = ""
    @State private var muscle = "Core"
    @State private var sets = 3
    @State private var reps = "10 reps"
    @State private var exercises: [Exercise] = []

    private let focuses = ["Full body", "Upper body", "Legs", "Core", "Cardio", "Mobility"]
    private let muscles = ["Chest", "Back", "Shoulders", "Arms", "Core",
                           "Glutes", "Legs", "Calves", "Cardio"]

    var body: some View {
        Form {
            Section("Workout") {
                TextField("Name", text: $name)
                Picker("Focus", selection: $focus) {
                    ForEach(focuses, id: \.self) { Text($0).tag($0) }
                }
                Stepper(value: $minutes, in: 5...120, step: 5) {
                    stepperLabel("Length", "\(minutes) min", valueWidth: 72)
                }
            }
            Section("Add exercise") {
                TextField("Exercise name", text: $exerciseName)
                Picker("Muscle", selection: $muscle) {
                    ForEach(muscles, id: \.self) { Text($0).tag($0) }
                }
                Stepper(value: $sets, in: 1...8) {
                    stepperLabel("Sets", "\(sets)", valueWidth: 40)
                }
                TextField("Reps (for example 10 reps)", text: $reps)
                Button("Add exercise") {
                    exercises.append(Exercise(name: exerciseName, muscle: muscle,
                                              sets: sets, reps: reps, restSeconds: 45))
                    exerciseName = ""
                }
                .disabled(exerciseName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            if !exercises.isEmpty {
                Section("Exercises") {
                    ForEach(exercises) { exercise in
                        HStack {
                            Text(exercise.name)
                            Spacer()
                            Text("\(exercise.sets) x \(exercise.reps)")
                                .foregroundStyle(.secondary)
                        }
                    }
                    .onDelete { offsets in exercises.remove(atOffsets: offsets) }
                }
            }
            Section {
                Button("Save workout") {
                    let workout = WorkoutTemplate(
                        id: "custom-\(UUID().uuidString)", name: name, focus: focus,
                        minutes: minutes, level: "Custom",
                        summary: "Your custom workout.", exercises: exercises,
                        isCustom: true)
                    store.addCustomWorkout(workout)
                    dismiss()
                }
                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty
                          || exercises.isEmpty)
            }
        }
        .navigationTitle("Custom workout")
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
        }
    }
}
