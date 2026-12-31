// Widgets.swift — reusable home-screen widget cards for Vitalis.
// Every widget reads real logged data from HealthStore (sample data is
// flagged wherever it appears); nothing here claims live sensor data.

import SwiftUI

// MARK: - Streak flame + calendar mini

struct StreakWidget: View {
    var streak: Int
    var bestStreak: Int
    var days: [HealthLogic.StreakDay]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                WidgetHeader(title: "Streak", symbol: "flame.fill",
                             color: Palette.amber,
                             trailing: "Best \(bestStreak)")
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("\(streak)")
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .stableNumericText()
                        .frame(minWidth: 44, alignment: .leading)
                    Text(streak == 1 ? "day" : "days")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    CentredSymbol(symbol: "flame.fill", size: 22,
                                  frameSize: 30)
                        .foregroundStyle(streak > 0 ? Palette.amber
                                                     : Color.secondary.opacity(0.4))
                        .symbolEffect(.bounce, value: reduceMotion ? 0 : streak)
                }
                HStack(spacing: 6) {
                    ForEach(days) { day in
                        VStack(spacing: 4) {
                            ZStack {
                                Circle()
                                    .fill(day.isActive
                                          ? Palette.amber.opacity(0.9)
                                          : Color.secondary.opacity(0.15))
                                if day.isActive {
                                    CentredSymbol(symbol: "flame.fill",
                                                  size: 11, weight: .bold,
                                                  frameSize: 30)
                                        .foregroundStyle(.white)
                                }
                            }
                            .frame(width: 30, height: 30)
                            .overlay(
                                Circle().stroke(day.isToday ? Palette.pine : .clear,
                                                lineWidth: 2))
                            Text(day.weekdayLabel)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(day.isToday ? .primary : .secondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                Text(streak > 0
                     ? "Log food, a workout or health today to keep it lit."
                     : "Log anything today to light the first flame.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Streak: \(streak) days. Best \(bestStreak) days.")
    }
}

// MARK: - Water glasses

/// Drawn drinking glass; fill level animates with logged water.
struct GlassShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.14, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX - rect.width * 0.14, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}

struct WaterWidget: View {
    var waterMl: Double
    var goalMl: Double
    var units: UnitSystem
    var hydration: HealthLogic.HydrationState
    var reminderEnabled: Bool
    var onAddGlass: () -> Void
    var onRemoveGlass: () -> Void
    var onEnableReminder: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                WidgetHeader(title: "Water", symbol: "drop.fill",
                             color: Palette.sky,
                             trailing: hydration.statusLabel)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(HealthLogic.waterLabel(ml: waterMl, units: units))
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .stableNumericText()
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(minWidth: 104, alignment: .leading)
                    Text("of \(HealthLogic.waterLabel(ml: goalMl, units: units))")
                        .font(.subheadline)
                        .stableNumericText()
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer()
                    if hydration.remainingMl > 0 {
                        Text("\(HealthLogic.waterLabel(ml: hydration.remainingMl, units: units)) to go")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Palette.sky)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                }
                // Tap a glass to fill up to it; tap the last filled
                // glass again to step back one.
                HStack(spacing: 6) {
                    ForEach(0..<hydration.glassesTotal, id: \.self) { index in
                        Button {
                            if index < hydration.glassesFilled
                                && index == hydration.glassesFilled - 1 {
                                onRemoveGlass()
                            } else if index >= hydration.glassesFilled {
                                onAddGlass()
                            }
                        } label: {
                            ZStack(alignment: .bottom) {
                                GlassShape()
                                    .fill(Color.secondary.opacity(0.12))
                                GlassShape()
                                    .fill(Palette.sky.opacity(0.85))
                                    .scaleEffect(
                                        y: index < hydration.glassesFilled ? 1 : 0.02,
                                        anchor: .bottom)
                                    .animation(reduceMotion ? nil
                                               : .spring(response: 0.5,
                                                         dampingFraction: 0.8)
                                                 .delay(Double(index) * 0.03),
                                               value: hydration.glassesFilled)
                                GlassShape()
                                    .stroke(Palette.sky.opacity(0.55), lineWidth: 1.5)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 42)
                        }
                        .buttonStyle(.pressable)
                        .accessibilityLabel(index < hydration.glassesFilled
                                            ? "Glass \(index + 1), filled"
                                            : "Add a glass of water")
                    }
                }
                HStack(spacing: 10) {
                    Button {
                        onAddGlass()
                    } label: {
                        HStack(alignment: .center, spacing: 7) {
                            CircularIconBadge(symbol: "plus", diameter: 22,
                                              iconSize: 11, weight: .bold,
                                              foreground: .white,
                                              background: Palette.sky)
                            Text("Add glass (250 ml)")
                        }
                        .font(.subheadline.weight(.semibold))
                    }
                    .buttonStyle(.pressable)
                    .foregroundStyle(Palette.sky)
                    Spacer()
                    if hydration.isBehindPace && !reminderEnabled {
                        Button {
                            onEnableReminder()
                        } label: {
                            HStack(alignment: .center, spacing: 7) {
                                CircularIconBadge(symbol: "bell.fill",
                                                  diameter: 22, iconSize: 11,
                                                  foreground: Palette.amber,
                                                  background: Palette.amber.opacity(0.18))
                                Text("Remind me")
                            }
                            .font(.subheadline.weight(.semibold))
                        }
                        .buttonStyle(.pressable)
                        .foregroundStyle(Palette.amber)
                        .transition(.opacity.combined(with: .scale(scale: 0.9)))
                    } else if reminderEnabled {
                        HStack(alignment: .center, spacing: 7) {
                            CircularIconBadge(symbol: "bell.fill",
                                              diameter: 22, iconSize: 11,
                                              foreground: .secondary,
                                              background: Color.secondary.opacity(0.14))
                            Text("Water reminder on")
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                    }
                }
                .frame(minHeight: 28)
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.3),
                           value: hydration.isBehindPace)
            }
        }
    }
}

// MARK: - Sleep

struct SleepWidget: View {
    var summary: HealthLogic.SleepSummary
    var onLog: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                WidgetHeader(title: "Sleep", symbol: "moon.zzz.fill",
                             color: Palette.pine,
                             trailing: summary.nightsLogged > 0
                                 ? "Avg \(String(format: "%.1f", summary.averageHours)) h"
                                 : nil)
                if summary.nightsLogged == 0 {
                    Text("No sleep logged yet. Add last night in the health log.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Button("Log sleep") { onLog() }
                        .buttonStyle(.bordered)
                        .tint(Palette.pine)
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(String(format: "%.1f", summary.latestHours))
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .stableNumericText()
                            .frame(minWidth: 72, alignment: .leading)
                        Text("hours")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(summary.label)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Palette.moss)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Palette.pine.opacity(0.15))
                            Capsule()
                                .fill(LinearGradient(
                                    colors: [Palette.pine, Palette.lime],
                                    startPoint: .leading, endPoint: .trailing))
                                .frame(width: geo.size.width
                                       * CGFloat(summary.fractionOfGoal))
                                .animation(reduceMotion ? nil
                                           : .spring(response: 0.65,
                                                     dampingFraction: 0.85),
                                           value: summary.fractionOfGoal)
                        }
                    }
                    .frame(height: 10)
                    Text("Last logged night, of an 8-hour guide. "
                         + "\(summary.nightsLogged) night\(summary.nightsLogged == 1 ? "" : "s") logged.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(summary.nightsLogged == 0
            ? "Sleep: nothing logged yet"
            : "Sleep: \(String(format: "%.1f", summary.latestHours)) hours, "
              + "\(summary.label). Average \(String(format: "%.1f", summary.averageHours)) hours.")
    }
}

// MARK: - Body signals (steps / energy / heart / weight)

struct BodySignalsWidget: View {
    var entry: HealthEntry?
    var units: UnitSystem
    var onLog: () -> Void

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                WidgetHeader(title: "Body signals", symbol: "heart.fill",
                             color: Palette.coral, trailing: "Today")
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())],
                          spacing: 10) {
                    signal("figure.walk", "Steps",
                           entry.map { $0.steps > 0 ? "\($0.steps)" : "—" } ?? "—")
                    signal("bolt.fill", "Energy",
                           entry.map { "\($0.energy) of 5" } ?? "—")
                    signal("waveform.path.ecg", "Resting HR",
                           entry?.restingHeartRate.map { "\($0) bpm" } ?? "—")
                    signal("scalemass.fill", "Weight",
                           entry?.weightKg.map {
                               HealthLogic.weightLabel(kg: $0, units: units)
                           } ?? "—")
                }
                Button(entry == nil ? "Log today's signals" : "Update signals") {
                    onLog()
                }
                .font(.subheadline.weight(.semibold))
                .buttonStyle(.pressable)
                .foregroundStyle(Palette.coral)
            }
        }
    }

    private func signal(_ symbol: String, _ label: String,
                        _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            IconTextLabel(title: label, symbol: symbol,
                          iconSize: 12, iconFrame: 18, spacing: 6)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(value)
                .font(.headline)
                .stableNumericText()
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 12)
            .fill(Palette.coral.opacity(0.08)))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(value)")
    }
}

// MARK: - Weekly activity mini chart

struct WeeklyActivityWidget: View {
    var days: [HealthLogic.DayActivity]
    var summary: HealthLogic.WeekSummary
    var calorieGoal: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var grown = false

    private var maxKcal: Double {
        max(calorieGoal, days.map { $0.kcal }.max() ?? 0, 1)
    }

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                WidgetHeader(title: "This week", symbol: "chart.bar.fill",
                             color: Palette.lime,
                             trailing: "\(summary.activeDays) of 7 active")
                HStack(alignment: .bottom, spacing: 8) {
                    ForEach(Array(days.enumerated()), id: \.element.id) { index, day in
                        VStack(spacing: 5) {
                            if day.workoutMinutes > 0 {
                                CentredSymbol(
                                    symbol: "figure.strengthtraining.traditional",
                                    size: 11, weight: .bold, frameSize: 16)
                                    .foregroundStyle(Palette.amber)
                            } else {
                                Color.clear.frame(width: 16, height: 16)
                            }
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .fill(day.kcal > 0
                                      ? LinearGradient(
                                            colors: [Palette.moss, Palette.lime],
                                            startPoint: .bottom, endPoint: .top)
                                      : LinearGradient(
                                            colors: [Color.secondary.opacity(0.18)],
                                            startPoint: .bottom, endPoint: .top))
                                .frame(height: barHeight(day))
                                .animation(reduceMotion ? nil
                                           : .spring(response: 0.6,
                                                     dampingFraction: 0.85)
                                             .delay(Double(index) * 0.05),
                                           value: grown)
                                .animation(reduceMotion ? nil
                                           : .spring(response: 0.6,
                                                     dampingFraction: 0.85),
                                           value: day.kcal)
                            Text(day.weekdayLabel)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(
                            "\(day.weekdayLabel): \(Int(day.kcal.rounded())) calories"
                            + (day.workoutMinutes > 0
                               ? ", \(day.workoutMinutes) workout minutes" : ""))
                    }
                }
                .frame(height: 118, alignment: .bottom)
                .onAppear { grown = true }
                HStack(spacing: 14) {
                    IconTextLabel(title: "\(summary.workouts) workouts",
                                  symbol: "bolt.fill",
                                  iconSize: 12, iconFrame: 16, spacing: 5)
                    IconTextLabel(title: "\(summary.workoutMinutes) min",
                                  symbol: "timer",
                                  iconSize: 12, iconFrame: 16, spacing: 5)
                    if summary.averageKcal > 0 {
                        IconTextLabel(
                            title: "Avg \(Int(summary.averageKcal.rounded())) kcal",
                            symbol: "flame.fill",
                            iconSize: 12, iconFrame: 16, spacing: 5)
                    }
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            }
        }
    }

    private func barHeight(_ day: HealthLogic.DayActivity) -> CGFloat {
        guard grown || reduceMotion else { return 6 }
        let fraction = HealthLogic.fraction(day.kcal, of: maxKcal)
        return max(6, CGFloat(fraction) * 78)
    }
}

// MARK: - Next workout

struct NextWorkoutWidget: View {
    var suggestion: HealthLogic.WorkoutSuggestion

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                WidgetHeader(title: "Next workout",
                             symbol: "figure.strengthtraining.traditional",
                             color: Palette.amber, trailing: nil)
                IconTextLabel(title: suggestion.reason, symbol: "sparkles",
                              iconSize: 12, iconFrame: 18, spacing: 6)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Palette.moss)
                    .lineLimit(2)
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(suggestion.workout.name)
                            .font(.title3.weight(.bold))
                            .lineLimit(2)
                            .minimumScaleFactor(0.85)
                        Text("\(suggestion.workout.focus) · "
                             + "\(suggestion.workout.minutes) min · "
                             + suggestion.workout.level)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Text(suggestion.workout.exercises.prefix(3)
                                .map { $0.name }.joined(separator: " · "))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    Spacer()
                    NavigationLink {
                        WorkoutDetailView(workout: suggestion.workout)
                    } label: {
                        HStack(alignment: .center, spacing: 6) {
                            CentredSymbol(symbol: "play.fill", size: 12,
                                          weight: .bold, frameSize: 16)
                            Text("Start")
                        }
                        .font(.subheadline.weight(.bold))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(Capsule().fill(Palette.pine))
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.pressable)
                    .accessibilityLabel("Start \(suggestion.workout.name)")
                }
                PulseDivider()
            }
        }
    }
}

// MARK: - Achievements

struct AchievementBadgeView: View {
    var achievement: HealthLogic.Achievement
    var compact: Bool = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .fill(achievement.unlocked
                          ? LinearGradient(colors: [Palette.amber, Palette.dawn],
                                           startPoint: .top, endPoint: .bottom)
                          : LinearGradient(
                                colors: [Color.secondary.opacity(0.18)],
                                startPoint: .top, endPoint: .bottom))
                CentredSymbol(symbol: achievement.symbol, size: 20,
                              weight: .bold,
                              frameSize: compact ? 54 : 64)
                    .foregroundStyle(achievement.unlocked
                                     ? Palette.ink : Color.secondary)
            }
            .frame(width: compact ? 54 : 64, height: compact ? 54 : 64,
                   alignment: .center)
            .overlay(alignment: .bottomTrailing) {
                if achievement.unlocked {
                    CentredSymbol(symbol: "checkmark.seal.fill",
                                  size: compact ? 15 : 17, weight: .bold,
                                  frameSize: compact ? 18 : 20)
                        .foregroundStyle(Palette.moss)
                        .offset(x: 3, y: 3)
                }
            }
            .scaleEffect(achievement.unlocked ? 1 : 0.94)
            .animation(reduceMotion ? nil
                       : .spring(response: 0.5, dampingFraction: 0.7),
                       value: achievement.unlocked)
            Text(achievement.title)
                .font(.caption.weight(.bold))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            if !compact {
                Text(achievement.detail)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                Text(achievement.unlocked ? "Unlocked"
                                          : achievement.progressLabel)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(achievement.unlocked
                                     ? Palette.moss : .secondary)
            }
        }
        .frame(width: compact ? 78 : 104)
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(achievement.title). \(achievement.detail). "
                            + (achievement.unlocked
                               ? "Unlocked"
                               : "Progress \(achievement.progressLabel)"))
    }
}

struct AchievementsWidget: View {
    var achievements: [HealthLogic.Achievement]
    var onSeeAll: () -> Void

    private var unlockedCount: Int {
        achievements.filter { $0.unlocked }.count
    }
    /// Unlocked first, then closest to unlocking.
    private var ordered: [HealthLogic.Achievement] {
        achievements.sorted {
            if $0.unlocked != $1.unlocked { return $0.unlocked }
            return $0.progress > $1.progress
        }
    }

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    WidgetHeader(title: "Achievements", symbol: "trophy.fill",
                                 color: Palette.amber,
                                 trailing: "\(unlockedCount) of \(achievements.count)")
                    Button("See all") { onSeeAll() }
                        .font(.subheadline.weight(.semibold))
                        .buttonStyle(.pressable)
                        .foregroundStyle(Palette.moss)
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 10) {
                        ForEach(Array(ordered.enumerated()), id: \.element.id) { index, badge in
                            AchievementBadgeView(achievement: badge, compact: true)
                                .cardEntrance(index)
                        }
                    }
                    .padding(.horizontal, 2)
                }
                if unlockedCount == 0 {
                    Text("Badges unlock from your real logs — first meal, "
                         + "first workout, streaks, sleep and more.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

struct AchievementsView: View {
    @Environment(HealthStore.self) private var store

    private var achievements: [HealthLogic.Achievement] { store.achievements }
    private var unlockedCount: Int {
        achievements.filter { $0.unlocked }.count
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Card {
                    VStack(spacing: 8) {
                        CentredSymbol(symbol: "trophy.fill", size: 34,
                                      frameSize: 44)
                            .foregroundStyle(Palette.amber)
                        Text("\(unlockedCount) of \(achievements.count) unlocked")
                            .font(.title3.weight(.bold))
                            .stableNumericText()
                        Text("Every badge is computed from your own logs on "
                             + "this phone. Nothing is awarded for data "
                             + "you did not log.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        if store.data.isSampleData { SampleBadge() }
                    }
                    .frame(maxWidth: .infinity)
                }
                .cardEntrance(0)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 12)],
                          spacing: 12) {
                    ForEach(Array(achievements.enumerated()),
                            id: \.element.id) { index, badge in
                        Card {
                            AchievementBadgeView(achievement: badge)
                                .frame(maxWidth: .infinity)
                        }
                        .cardEntrance(index + 1)
                    }
                }
                PulseDivider()
                DisclaimerText()
            }
            .padding()
        }
        .background(DawnBackground())
        .navigationTitle("Achievements")
    }
}
