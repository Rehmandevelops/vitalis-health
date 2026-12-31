// HealthLogic.swift — pure, unit-tested calculations for Vitalis.
// Estimates only; the app shows a medical disclaimer wherever these appear.

import Foundation

enum HealthLogic {

    // MARK: - Body metrics

    static func bmi(weightKg: Double, heightCm: Double) -> Double {
        guard weightKg > 0, heightCm > 0 else { return 0 }
        let metres = heightCm / 100
        return weightKg / (metres * metres)
    }

    static func bmiCategory(_ bmi: Double) -> String {
        guard bmi > 0 else { return "Not set" }
        switch bmi {
        case ..<18.5: return "Underweight"
        case ..<25: return "Healthy range"
        case ..<30: return "Overweight"
        default: return "Obese range"
        }
    }

    /// Mifflin-St Jeor basal metabolic rate (kcal/day).
    static func bmr(weightKg: Double, heightCm: Double, age: Int, sex: Sex) -> Double {
        guard weightKg > 0, heightCm > 0, age > 0 else { return 0 }
        let base = 10 * weightKg + 6.25 * heightCm - 5 * Double(age)
        switch sex {
        case .male: return base + 5
        case .female: return base - 161
        case .other: return base - 78
        }
    }

    static func tdee(bmr: Double, activity: ActivityLevel) -> Double {
        max(0, bmr * activity.factor)
    }

    /// Daily calorie goal from TDEE and goal, floored for safety.
    static func calorieGoal(tdee: Double, goal: Goal) -> Double {
        max(1200, tdee + goal.calorieAdjustment)
    }

    static func calorieGoal(profile: Profile) -> Double {
        if let override = profile.calorieGoalOverride, override > 0 {
            return override
        }
        let rate = bmr(weightKg: profile.weightKg, heightCm: profile.heightCm,
                       age: profile.age, sex: profile.sex)
        return calorieGoal(tdee: tdee(bmr: rate, activity: profile.activity),
                           goal: profile.goal)
    }

    // MARK: - Macros

    struct MacroTargets: Equatable {
        var protein: Double
        var carbs: Double
        var fat: Double
    }

    /// Protein by body weight, fat at 25% of calories, carbs take the rest.
    static func macroTargets(calories: Double, weightKg: Double, goal: Goal) -> MacroTargets {
        guard calories > 0 else { return MacroTargets(protein: 0, carbs: 0, fat: 0) }
        let perKg = goal == .gain ? 2.0 : (goal == .lose ? 1.8 : 1.6)
        let protein = max(0, weightKg * perKg)
        let fat = calories * 0.25 / 9
        let remaining = calories - protein * 4 - fat * 9
        let carbs = max(0, remaining / 4)
        return MacroTargets(protein: protein, carbs: carbs, fat: fat)
    }

    static func caloriesFromMacros(protein: Double, carbs: Double, fat: Double) -> Double {
        protein * 4 + carbs * 4 + fat * 9
    }

    /// Share of calories from each macro, as fractions summing to ~1.
    static func macroShares(protein: Double, carbs: Double, fat: Double)
        -> (protein: Double, carbs: Double, fat: Double) {
        let total = caloriesFromMacros(protein: protein, carbs: carbs, fat: fat)
        guard total > 0 else { return (0, 0, 0) }
        return (protein * 4 / total, carbs * 4 / total, fat * 9 / total)
    }

    // MARK: - Progress helpers

    static func fraction(_ value: Double, of goal: Double) -> Double {
        guard goal > 0 else { return 0 }
        return min(1, max(0, value / goal))
    }

    /// Consecutive-day streak ending today (or yesterday, so an
    /// unlogged morning does not break the streak visually).
    static func streak(activeDays: Set<Date>, today: Date,
                       calendar: Calendar = .current) -> Int {
        let days = Set(activeDays.map { calendar.startOfDay(for: $0) })
        var cursor = calendar.startOfDay(for: today)
        if !days.contains(cursor) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: cursor),
                  days.contains(yesterday) else { return 0 }
            cursor = yesterday
        }
        var count = 0
        while days.contains(cursor) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor)
            else { break }
            cursor = previous
        }
        return count
    }

    static func waterGoalMl(weightKg: Double) -> Double {
        guard weightKg > 0 else { return 2000 }
        return min(4000, max(1500, weightKg * 33))
    }

    /// Rough workout energy estimate (MET-style), labelled an estimate in UI.
    static func workoutKcal(minutes: Int, weightKg: Double, intensity: Double = 6) -> Double {
        guard minutes > 0, weightKg > 0 else { return 0 }
        return intensity * 3.5 * weightKg / 200 * Double(minutes)
    }

    // MARK: - Appearance

    /// Auto: day 06:00-18:59, night otherwise (by local clock).
    static func resolvedIsNight(mode: AppearanceMode, hour: Int) -> Bool {
        switch mode {
        case .day: return false
        case .night: return true
        case .auto: return hour < 6 || hour >= 19
        }
    }

    // MARK: - Units

    static func kgToLb(_ kg: Double) -> Double { kg * 2.2046226218 }
    static func lbToKg(_ lb: Double) -> Double { lb / 2.2046226218 }
    static func cmToInches(_ cm: Double) -> Double { cm / 2.54 }
    static func inchesToCm(_ inches: Double) -> Double { inches * 2.54 }

    static func weightLabel(kg: Double, units: UnitSystem) -> String {
        switch units {
        case .metric: return String(format: "%.1f kg", kg)
        case .imperial: return String(format: "%.1f lb", kgToLb(kg))
        }
    }

    static func heightLabel(cm: Double, units: UnitSystem) -> String {
        switch units {
        case .metric: return String(format: "%.0f cm", cm)
        case .imperial:
            let totalInches = Int(cmToInches(cm).rounded())
            return "\(totalInches / 12) ft \(totalInches % 12) in"
        }
    }

    static func waterLabel(ml: Double, units: UnitSystem) -> String {
        switch units {
        case .metric:
            return ml >= 1000 ? String(format: "%.1f L", ml / 1000)
                              : String(format: "%.0f ml", ml)
        case .imperial:
            return String(format: "%.0f fl oz", ml / 29.5735)
        }
    }

    // MARK: - Food search and barcode

    static func searchFoods(_ query: String, in foods: [FoodItem]) -> [FoodItem] {
        let needle = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !needle.isEmpty else { return foods }
        return foods.filter {
            $0.name.lowercased().contains(needle)
                || $0.category.lowercased().contains(needle)
        }
    }

    /// Looks up a barcode in the local catalogue. Demo codes are
    /// placeholder catalogue entries, not real retail products.
    static func food(forBarcode code: String, in foods: [FoodItem]) -> FoodItem? {
        let cleaned = code.filter { $0.isNumber }
        guard !cleaned.isEmpty else { return nil }
        return foods.first { $0.barcode == cleaned }
    }

    // MARK: - Widgets data (streak calendar, week, water, sleep)

    struct StreakDay: Equatable, Identifiable {
        var date: Date
        var isActive: Bool
        var isToday: Bool
        var weekdayLabel: String
        var id: Date { date }
    }

    struct DayActivity: Equatable, Identifiable {
        var date: Date
        var kcal: Double
        var workoutMinutes: Int
        var steps: Int
        var isActive: Bool
        var weekdayLabel: String
        var id: Date { date }
    }

    struct WeekSummary: Equatable {
        var activeDays: Int
        var workouts: Int
        var workoutMinutes: Int
        var averageKcal: Double
        var totalSteps: Int
    }

    struct SleepSummary: Equatable {
        var latestHours: Double
        var averageHours: Double
        var nightsLogged: Int
        var fractionOfGoal: Double
        var label: String
    }

    struct HydrationState: Equatable {
        var fraction: Double
        var remainingMl: Double
        var glassesFilled: Int
        var glassesTotal: Int
        var statusLabel: String
        var isBehindPace: Bool
    }

    struct WorkoutSuggestion: Equatable {
        var workout: WorkoutTemplate
        var reason: String
    }

    struct Achievement: Equatable, Identifiable {
        var id: String
        var title: String
        var detail: String
        var symbol: String
        var unlocked: Bool
        /// 0...1 progress toward unlocking.
        var progress: Double
        var progressLabel: String
    }

    private static func weekdayLabel(for date: Date, calendar: Calendar) -> String {
        let labels = ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]
        let index = calendar.component(.weekday, from: date) - 1
        return labels.indices.contains(index) ? labels[index] : ""
    }

    /// Longest run of consecutive active days anywhere in the history.
    static func bestStreak(activeDays: Set<Date>,
                           calendar: Calendar = .current) -> Int {
        let days = Set(activeDays.map { calendar.startOfDay(for: $0) })
        var best = 0
        for day in days {
            // Only count from the first day of a run.
            if let previous = calendar.date(byAdding: .day, value: -1, to: day),
               days.contains(previous) { continue }
            var count = 0
            var cursor = day
            while days.contains(cursor) {
                count += 1
                guard let next = calendar.date(byAdding: .day, value: 1, to: cursor)
                else { break }
                cursor = next
            }
            best = max(best, count)
        }
        return best
    }

    /// Last `count` days ending today, oldest first, for the streak
    /// calendar widget.
    static func streakCalendar(activeDays: Set<Date>, count: Int = 7,
                               today: Date,
                               calendar: Calendar = .current) -> [StreakDay] {
        let days = Set(activeDays.map { calendar.startOfDay(for: $0) })
        let todayStart = calendar.startOfDay(for: today)
        return (0..<max(1, count)).reversed().compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset,
                                          to: todayStart) else { return nil }
            return StreakDay(date: day, isActive: days.contains(day),
                             isToday: offset == 0,
                             weekdayLabel: weekdayLabel(for: day, calendar: calendar))
        }
    }

    /// Per-day activity for the last 7 days ending today (oldest first),
    /// computed only from logged meals, sessions and health entries.
    static func weekActivity(meals: [MealEntry], sessions: [WorkoutSession],
                             health: [HealthEntry], ending today: Date,
                             calendar: Calendar = .current) -> [DayActivity] {
        let todayStart = calendar.startOfDay(for: today)
        return (0..<7).reversed().compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset,
                                          to: todayStart) else { return nil }
            let dayMeals = meals.filter { calendar.isDate($0.date, inSameDayAs: day) }
            let daySessions = sessions.filter {
                calendar.isDate($0.date, inSameDayAs: day)
            }
            let steps = health.first {
                calendar.isDate($0.date, inSameDayAs: day)
            }?.steps ?? 0
            return DayActivity(
                date: day,
                kcal: dayMeals.reduce(0) { $0 + $1.kcal },
                workoutMinutes: daySessions.reduce(0) { $0 + $1.minutes },
                steps: steps,
                isActive: !dayMeals.isEmpty || !daySessions.isEmpty,
                weekdayLabel: weekdayLabel(for: day, calendar: calendar))
        }
    }

    static func weekSummary(days: [DayActivity], sessions: [WorkoutSession],
                            ending today: Date,
                            calendar: Calendar = .current) -> WeekSummary {
        let weekAgo = calendar.date(byAdding: .day, value: -7, to: today) ?? today
        let weekSessions = sessions.filter { $0.date > weekAgo && $0.date <= today }
        let loggedDays = days.filter { $0.kcal > 0 }
        return WeekSummary(
            activeDays: days.filter { $0.isActive }.count,
            workouts: weekSessions.count,
            workoutMinutes: days.reduce(0) { $0 + $1.workoutMinutes },
            averageKcal: loggedDays.isEmpty ? 0
                : loggedDays.reduce(0) { $0 + $1.kcal } / Double(loggedDays.count),
            totalSteps: days.reduce(0) { $0 + $1.steps })
    }

    /// Glasses for the water widget: one glass is 250 ml by default.
    static func waterGlasses(waterMl: Double, goalMl: Double,
                             glassMl: Double = 250) -> (filled: Int, total: Int) {
        let safeGlass = glassMl > 0 ? glassMl : 250
        let total = min(12, max(1, Int((max(0, goalMl) / safeGlass).rounded(.up))))
        let filled = waterMl >= goalMl && goalMl > 0
            ? total
            : min(total, max(0, Int(max(0, waterMl) / safeGlass)))
        return (filled, total)
    }

    /// Hydration pace across waking hours (06:00-22:00). A state label
    /// only — no claim that a reminder was sent.
    static func hydrationState(waterMl: Double, goalMl: Double,
                               hour: Int) -> HydrationState {
        let glasses = waterGlasses(waterMl: waterMl, goalMl: goalMl)
        let fraction = fraction(waterMl, of: goalMl)
        let expected = min(1, max(0, Double(hour - 6) / 16))
        let behind = hour >= 9 && hour < 22 && fraction + 0.15 < expected
        let label: String
        if goalMl > 0 && waterMl >= goalMl {
            label = "Goal reached"
        } else if behind {
            label = "Behind today's pace"
        } else if waterMl <= 0 {
            label = "No water logged yet"
        } else {
            label = "On pace"
        }
        return HydrationState(fraction: fraction,
                              remainingMl: max(0, goalMl - waterMl),
                              glassesFilled: glasses.filled,
                              glassesTotal: glasses.total,
                              statusLabel: label,
                              isBehindPace: behind)
    }

    static func sleepSummary(health: [HealthEntry],
                             goalHours: Double = 8) -> SleepSummary {
        let nights = health.filter { $0.sleepHours > 0 }
            .sorted { $0.date > $1.date }
        guard let latest = nights.first else {
            return SleepSummary(latestHours: 0, averageHours: 0, nightsLogged: 0,
                                fractionOfGoal: 0, label: "No sleep logged yet")
        }
        let recent = Array(nights.prefix(7))
        let average = recent.reduce(0) { $0 + $1.sleepHours } / Double(recent.count)
        let label: String
        switch latest.sleepHours {
        case 7.5...: label = "Well rested"
        case 6.5..<7.5: label = "Decent night"
        case 5..<6.5: label = "Short night"
        default: label = "Very short night"
        }
        return SleepSummary(latestHours: latest.sleepHours,
                            averageHours: average,
                            nightsLogged: nights.count,
                            fractionOfGoal: fraction(latest.sleepHours, of: goalHours),
                            label: label)
    }

    /// Next-workout suggestion from real history: after training today,
    /// suggest recovery/mobility; otherwise the workout done least
    /// recently (never-done first), avoiding yesterday's focus when an
    /// alternative exists. Deterministic for the same inputs.
    static func suggestedWorkout(workouts: [WorkoutTemplate],
                                 sessions: [WorkoutSession],
                                 today: Date,
                                 calendar: Calendar = .current)
        -> WorkoutSuggestion? {
        guard !workouts.isEmpty else { return nil }
        let trainedToday = sessions.contains {
            calendar.isDate($0.date, inSameDayAs: today)
        }
        let trainedNamesToday = Set(sessions.filter {
            calendar.isDate($0.date, inSameDayAs: today)
        }.map { $0.workoutName })
        if trainedToday,
           let recovery = workouts.first(where: {
               $0.focus == "Mobility" && !trainedNamesToday.contains($0.name)
           }) {
            return WorkoutSuggestion(
                workout: recovery,
                reason: "You already trained today — gentle recovery next")
        }
        let lastDone: [String: Date] = Dictionary(
            sessions.map { ($0.workoutName, $0.date) },
            uniquingKeysWith: { max($0, $1) })
        let lastFocus = sessions.max { $0.date < $1.date }?.focus
        let ranked = workouts.enumerated().sorted { lhs, rhs in
            let leftDate = lastDone[lhs.element.name]
            let rightDate = lastDone[rhs.element.name]
            switch (leftDate, rightDate) {
            case (nil, nil): return lhs.offset < rhs.offset
            case (nil, _): return true
            case (_, nil): return false
            case let (left?, right?):
                return left == right ? lhs.offset < rhs.offset : left < right
            }
        }.map { $0.element }
        let pick = ranked.first { $0.focus != lastFocus } ?? ranked.first
        guard let pick else { return nil }
        let reason: String
        if lastDone[pick.name] == nil {
            reason = sessions.isEmpty ? "A good first session"
                                      : "Not tried yet"
        } else if let lastFocus, pick.focus != lastFocus {
            reason = "Balances your last \(lastFocus.lowercased()) session"
        } else {
            reason = "Longest since you did this one"
        }
        return WorkoutSuggestion(workout: pick, reason: reason)
    }

    // MARK: - Achievements (computed from logs only, never awarded
    // for sample claims beyond what the flagged data actually shows)

    static func achievements(meals: [MealEntry], sessions: [WorkoutSession],
                             health: [HealthEntry], profile: Profile,
                             today: Date,
                             calendar: Calendar = .current) -> [Achievement] {
        var active = Set(meals.map { calendar.startOfDay(for: $0.date) })
        active.formUnion(sessions.map { calendar.startOfDay(for: $0.date) })
        active.formUnion(health.filter {
            $0.waterMl > 0 || $0.steps > 0 || $0.sleepHours > 0 || $0.weightKg != nil
        }.map { calendar.startOfDay(for: $0.date) })
        let currentStreak = streak(activeDays: active, today: today,
                                   calendar: calendar)
        let longestStreak = bestStreak(activeDays: active, calendar: calendar)
        let goal = calorieGoal(profile: profile)
        let proteinTarget = macroTargets(calories: goal,
                                         weightKg: profile.weightKg,
                                         goal: profile.goal).protein
        let mealsByDay = Dictionary(grouping: meals) {
            calendar.startOfDay(for: $0.date)
        }
        let proteinDays = mealsByDay.values.filter {
            $0.reduce(0) { $0 + $1.protein } >= proteinTarget && proteinTarget > 0
        }.count
        let balancedDays = mealsByDay.values.filter { dayMeals in
            let kcal = dayMeals.reduce(0) { $0 + $1.kcal }
            let protein = dayMeals.reduce(0) { $0 + $1.protein }
            return goal > 0 && kcal >= goal * 0.9 && kcal <= goal * 1.1
                && protein >= proteinTarget * 0.8
        }.count
        let waterDays = health.filter {
            profile.waterGoalMl > 0 && $0.waterMl >= profile.waterGoalMl
        }.count
        let sleepNights = health.filter { $0.sleepHours >= 7 }.count
        let stepDays = health.filter { $0.steps >= 10000 }.count
        let weekAgo = calendar.date(byAdding: .day, value: -7, to: today) ?? today
        let workoutsThisWeek = sessions.filter {
            $0.date > weekAgo && $0.date <= today
        }.count
        let totalMinutes = sessions.reduce(0) { $0 + $1.minutes }

        func badge(_ id: String, _ title: String, _ detail: String,
                   _ symbol: String, _ value: Int, _ target: Int) -> Achievement {
            Achievement(id: id, title: title, detail: detail, symbol: symbol,
                        unlocked: value >= target,
                        progress: fraction(Double(value), of: Double(target)),
                        progressLabel: "\(min(value, target)) of \(target)")
        }
        return [
            badge("first-meal", "First plate", "Log your first meal",
                  "fork.knife", meals.isEmpty ? 0 : 1, 1),
            badge("first-workout", "First session", "Finish your first workout",
                  "figure.strengthtraining.traditional",
                  sessions.isEmpty ? 0 : 1, 1),
            badge("streak-3", "Three dawns", "Reach a 3-day streak",
                  "flame.fill", max(currentStreak, longestStreak), 3),
            badge("streak-7", "Week of dawns", "Reach a 7-day streak",
                  "sunrise.fill", max(currentStreak, longestStreak), 7),
            badge("workouts-5", "Regular", "Finish 5 workouts",
                  "bolt.fill", sessions.count, 5),
            badge("workouts-10", "Atlas athlete", "Finish 10 workouts",
                  "trophy.fill", sessions.count, 10),
            badge("week-warrior", "Week warrior", "3 workouts in 7 days",
                  "calendar.badge.checkmark", workoutsThisWeek, 3),
            badge("minutes-300", "Five hours strong",
                  "300 total workout minutes", "timer", totalMinutes, 300),
            badge("protein-day", "Protein plate",
                  "Hit your protein target in a day", "leaf.fill",
                  proteinDays, 1),
            badge("balanced-day", "Balanced day",
                  "Calories near goal with strong protein", "target",
                  balancedDays, 1),
            badge("water-day", "Full glass", "Reach your water goal in a day",
                  "drop.fill", waterDays, 1),
            badge("sleep-7", "Rested", "Sleep 7 hours or more",
                  "moon.zzz.fill", sleepNights, 1),
            badge("steps-10k", "Ten thousand", "Walk 10,000 steps in a day",
                  "figure.walk", stepDays, 1)
        ]
    }
}
