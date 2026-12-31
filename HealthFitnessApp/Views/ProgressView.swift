// ProgressView.swift — charts, BMI/TDEE, streak, health log.

import Charts
import SwiftUI

struct ProgressView: View {
    @Environment(HealthStore.self) private var store
    @State private var showHealthLog = false
    @State private var showAchievements = false

    private struct ChartPoint: Identifiable {
        var id = UUID()
        var date: Date
        var value: Double
    }
    private var weightPoints: [ChartPoint] {
        store.data.health.compactMap { entry in
            entry.weightKg.map { ChartPoint(date: entry.date, value: $0) }
        }.sorted { $0.date < $1.date }
    }
    private var last7Days: [ChartPoint] {
        let cal = Calendar.current
        return (0..<7).reversed().map { offset in
            let day = cal.date(byAdding: .day, value: -offset, to: Date()) ?? Date()
            return ChartPoint(date: day, value: store.totals(on: day).kcal)
        }
    }
    private var workoutsThisWeek: Int {
        let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        return store.data.sessions.filter { $0.date >= weekAgo }.count
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    statsRow.cardEntrance(0)
                    AchievementsWidget(achievements: store.achievements) {
                        showAchievements = true
                    }
                    .cardEntrance(1)
                    WeeklyActivityWidget(days: store.weekActivity,
                                         summary: store.weekSummary,
                                         calorieGoal: HealthLogic.calorieGoal(
                                            profile: store.profile))
                        .cardEntrance(2)
                    weightCard.cardEntrance(3)
                    caloriesCard.cardEntrance(4)
                    bmiCard.cardEntrance(5)
                    sessionsCard.cardEntrance(6)
                    Button {
                        showHealthLog = true
                    } label: {
                        HStack(alignment: .center, spacing: 7) {
                            CentredSymbol(symbol: "heart.text.square.fill",
                                          size: 16, frameSize: 22)
                            Text("Log health entry")
                        }
                        .frame(maxWidth: .infinity, minHeight: 28,
                               alignment: .center)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Palette.pine)
                    if store.data.isSampleData { SampleBadge() }
                    DisclaimerText()
                }
                .padding()
            }
            .background(DawnBackground())
            .navigationTitle("Progress")
            .sheet(isPresented: $showHealthLog) {
                NavigationStack { HealthLogView() }
                    .sheetPolish(detents: [.medium, .large])
            }
            .sheet(isPresented: $showAchievements) {
                NavigationStack { AchievementsView() }
                    .sheetPolish(detents: [.medium, .large])
            }
        }
    }

    private var statsRow: some View {
        HStack(spacing: 12) {
            statCard("\(store.streak)", "day streak", "flame.fill", Palette.amber)
            statCard("\(workoutsThisWeek)", "workouts / week",
                     "figure.strengthtraining.traditional", Palette.lime)
            statCard("\(store.data.sessions.count)", "total workouts",
                     "trophy.fill", Palette.sky)
        }
    }

    private func statCard(_ value: String, _ label: String,
                          _ symbol: String, _ color: Color) -> some View {
        Card {
            VStack(spacing: 4) {
                CentredSymbol(symbol: symbol, size: 18, frameSize: 28)
                    .foregroundStyle(color)
                Text(value).font(.title2.weight(.bold))
                    .stableNumericText()
                    .lineLimit(1).minimumScaleFactor(0.7)
                    .frame(minHeight: 30, alignment: .center)
                Text(label)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var weightCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                Text("Weight").font(.headline)
                if weightPoints.count < 2 {
                    Text("Log weight on two different days to see your trend line.")
                        .foregroundStyle(.secondary)
                } else {
                    Chart(weightPoints) { point in
                        LineMark(x: .value("Date", point.date),
                                 y: .value("Weight (kg)", point.value))
                        .foregroundStyle(Palette.moss)
                        .interpolationMethod(.catmullRom)
                        PointMark(x: .value("Date", point.date),
                                  y: .value("Weight (kg)", point.value))
                        .foregroundStyle(Palette.amber)
                    }
                    .chartYScale(domain: .automatic(includesZero: false))
                    .frame(height: 180)
                    if let first = weightPoints.first, let last = weightPoints.last {
                        let change = last.value - first.value
                        Text("Change: \(String(format: "%+.1f", change)) kg since "
                             + first.date.formatted(date: .abbreviated, time: .omitted))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Palette.moss)
                    }
                }
            }
        }
    }

    private var caloriesCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                Text("Calories, last 7 days").font(.headline)
                Chart(last7Days) { point in
                    BarMark(x: .value("Day", point.date, unit: .day),
                            y: .value("kcal", point.value))
                    .foregroundStyle(Palette.lime.gradient)
                    .cornerRadius(4)
                }
                .frame(height: 160)
                Text("Goal: \(Int(HealthLogic.calorieGoal(profile: store.profile).rounded())) kcal/day (estimate)")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
    }

    private var bmiCard: some View {
        let profile = store.profile
        let bmi = HealthLogic.bmi(weightKg: profile.weightKg, heightCm: profile.heightCm)
        let bmr = HealthLogic.bmr(weightKg: profile.weightKg, heightCm: profile.heightCm,
                                  age: profile.age, sex: profile.sex)
        let tdee = HealthLogic.tdee(bmr: bmr, activity: profile.activity)
        return Card {
            VStack(alignment: .leading, spacing: 10) {
                Text("Body metrics (estimates)").font(.headline)
                metricRow("BMI", String(format: "%.1f", bmi), HealthLogic.bmiCategory(bmi))
                metricRow("BMR", "\(Int(bmr.rounded())) kcal", "at rest")
                metricRow("TDEE", "\(Int(tdee.rounded())) kcal", profile.activity.label)
                metricRow("Daily goal",
                          "\(Int(HealthLogic.calorieGoal(profile: profile).rounded())) kcal",
                          profile.goal.label)
                metricRow("Weight",
                          HealthLogic.weightLabel(kg: profile.weightKg, units: profile.units),
                          HealthLogic.heightLabel(cm: profile.heightCm, units: profile.units))
                PulseDivider()
                Text("BMI does not account for muscle mass or body composition.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
    }

    private func metricRow(_ label: String, _ value: String, _ note: String) -> some View {
        HStack(spacing: 8) {
            Text(label).font(.subheadline.weight(.semibold))
                .lineLimit(1).minimumScaleFactor(0.8)
            Spacer(minLength: 8)
            Text(value).font(.subheadline.weight(.bold))
                .stableNumericText()
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .frame(width: 96, alignment: .trailing)
                .layoutPriority(1)
            Text(note)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.trailing)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
                .frame(width: 100, alignment: .trailing)
        }
    }

    private var sessionsCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                Text("Recent workouts").font(.headline)
                let recent = store.data.sessions.sorted { $0.date > $1.date }.prefix(6)
                if recent.isEmpty {
                    Text("No workouts logged yet. Your first session will appear here.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(recent)) { session in
                        HStack {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(session.workoutName)
                                    .font(.subheadline.weight(.semibold))
                                Text(session.date.formatted(date: .abbreviated,
                                                             time: .omitted)
                                     + " - \(session.completedSets)/\(session.totalSets) sets")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("\(session.minutes) min")
                                .font(.subheadline)
                                .stableNumericText()
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .frame(minWidth: 64, alignment: .trailing)
                        }
                    }
                }
            }
        }
    }
}

struct HealthLogView: View {
    @Environment(HealthStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var weight = ""
    @State private var waterMl: Double = 0
    @State private var steps = ""
    @State private var sleepHours: Double = 0
    @State private var energy: Double = 3
    @State private var heartRate = ""
    @State private var note = ""
    @State private var loaded = false

    var body: some View {
        Form {
            Section("Today") {
                TextField("Weight (\(store.profile.units == .metric ? "kg" : "lb"))",
                          text: $weight)
                    .keyboardType(.decimalPad)
                SliderValueRow(
                    title: "Water", value: $waterMl,
                    range: 0...4000, step: 50,
                    valueLabel: HealthLogic.waterLabel(
                        ml: waterMl, units: store.profile.units),
                    valueWidth: 104, tint: Palette.sky)
                TextField("Steps", text: $steps).keyboardType(.numberPad)
                SliderValueRow(
                    title: "Sleep", value: $sleepHours,
                    range: 0...14, step: 0.5,
                    valueLabel: sleepHours > 0
                        ? "\(String(format: "%.1f", sleepHours)) hours"
                        : "Not set",
                    valueWidth: 96, tint: Palette.moss)
                SliderValueRow(
                    title: "Energy", value: $energy,
                    range: 1...5, step: 1,
                    valueLabel: "\(Int(energy.rounded())) of 5",
                    valueWidth: 64, tint: Palette.amber)
                TextField("Resting heart rate (bpm, optional)", text: $heartRate)
                    .keyboardType(.numberPad)
                TextField("Note", text: $note, axis: .vertical)
            }
            Section {
                Button("Save entry") { save() }
                    .buttonStyle(.borderedProminent)
                    .tint(Palette.pine)
            }
            if !store.data.health.isEmpty {
                Section("History") {
                    ForEach(store.data.health.sorted { $0.date > $1.date }.prefix(10)) { entry in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.date.formatted(date: .abbreviated, time: .omitted))
                                .font(.subheadline.weight(.semibold))
                            Text(historyLine(entry))
                                .font(.caption).foregroundStyle(.secondary)
                            if !entry.note.isEmpty {
                                Text(entry.note).font(.caption)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Health log")
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
        }
        .onAppear {
            guard !loaded else { return }
            loaded = true
            if let entry = store.health(on: Date()) {
                if let kg = entry.weightKg {
                    let shown = store.profile.units == .metric
                        ? kg : HealthLogic.kgToLb(kg)
                    weight = String(format: "%.1f", shown)
                }
                waterMl = entry.waterMl
                steps = entry.steps > 0 ? String(entry.steps) : ""
                sleepHours = entry.sleepHours
                energy = Double(entry.energy)
                heartRate = entry.restingHeartRate.map { String($0) } ?? ""
                note = entry.note
            }
        }
    }

    private func historyLine(_ entry: HealthEntry) -> String {
        var parts: [String] = []
        if let kg = entry.weightKg {
            parts.append(HealthLogic.weightLabel(kg: kg, units: store.profile.units))
        }
        if entry.waterMl > 0 {
            parts.append(HealthLogic.waterLabel(ml: entry.waterMl, units: store.profile.units))
        }
        if entry.steps > 0 { parts.append("\(entry.steps) steps") }
        if entry.sleepHours > 0 {
            parts.append(String(format: "%.1f h sleep", entry.sleepHours))
        }
        return parts.isEmpty ? "Entry" : parts.joined(separator: " - ")
    }

    private func save() {
        var weightKg: Double?
        if let value = Double(weight), value > 0 {
            weightKg = store.profile.units == .metric
                ? value : HealthLogic.lbToKg(value)
        }
        let entry = HealthEntry(
            date: Date(), weightKg: weightKg,
            waterMl: min(6000, max(0, waterMl)),
            steps: min(100000, max(0, Int(steps) ?? 0)),
            sleepHours: min(24, max(0, sleepHours)),
            energy: min(5, max(1, Int(energy))),
            restingHeartRate: Int(heartRate).flatMap {
                (30...220).contains($0) ? $0 : nil
            },
            note: note)
        store.upsertHealth(entry)
        dismiss()
    }
}
