// HealthStore.swift — on-device JSON store for Vitalis.
// No account, no network. Atomic writes; a corrupt file is renamed
// aside, never overwritten. Fresh installs start empty (onboarding);
// sample data loads only from an explicit, flagged user action or the
// DEBUG screenshot route.

import Foundation
import Observation

@Observable
final class HealthStore {
    private(set) var data: AppData
    private(set) var lastError: String?

    private let directory: URL
    private let fileURL: URL

    init(directory: URL? = nil) {
        let base = directory ?? Self.defaultDirectory()
        self.directory = base
        self.fileURL = base.appendingPathComponent("data.json")
        let result = Self.load(from: fileURL, in: base)
        self.data = result.data
        self.lastError = result.error
    }

    #if DEBUG
    init(directory: URL, seededData: AppData) {
        self.directory = directory
        self.fileURL = directory.appendingPathComponent("data.json")
        self.data = seededData
        self.lastError = nil
    }
    #endif

    private static func defaultDirectory() -> URL {
        let support = FileManager.default.urls(for: .applicationSupportDirectory,
                                               in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return support.appendingPathComponent("HealthFitnessApp", isDirectory: true)
    }

    private static func load(from fileURL: URL, in directory: URL)
        -> (data: AppData, error: String?) {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return (.empty, nil)
        }
        do {
            let raw = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return (try decoder.decode(AppData.self, from: raw), nil)
        } catch {
            let stamp = Int(Date().timeIntervalSince1970)
            let aside = directory.appendingPathComponent("data-corrupt-\(stamp).json")
            try? FileManager.default.moveItem(at: fileURL, to: aside)
            return (.empty,
                    "Your saved data could not be read, so the app started fresh. "
                    + "The original file was kept on this device as \(aside.lastPathComponent).")
        }
    }

    func save() {
        do {
            try FileManager.default.createDirectory(at: directory,
                                                    withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(data).write(to: fileURL, options: [.atomic])
            lastError = nil
        } catch {
            lastError = "Could not save: \(error.localizedDescription)"
        }
    }

    // MARK: - Derived

    var profile: Profile { data.profile ?? Profile() }
    var isOnboarded: Bool { data.hasCompletedOnboarding && data.profile != nil }
    var allFoods: [FoodItem] { data.customFoods + FoodDatabase.all }
    var allWorkouts: [WorkoutTemplate] { data.customWorkouts + WorkoutLibrary.all }

    func meals(on day: Date) -> [MealEntry] {
        data.meals.filter { Calendar.current.isDate($0.date, inSameDayAs: day) }
            .sorted { $0.date < $1.date }
    }

    func totals(on day: Date) -> (kcal: Double, protein: Double, carbs: Double, fat: Double) {
        meals(on: day).reduce((0, 0, 0, 0)) { acc, meal in
            (acc.0 + meal.kcal, acc.1 + meal.protein, acc.2 + meal.carbs, acc.3 + meal.fat)
        }
    }

    func health(on day: Date) -> HealthEntry? {
        data.health.first { Calendar.current.isDate($0.date, inSameDayAs: day) }
    }

    var activeDays: Set<Date> {
        var days = Set(data.meals.map { Calendar.current.startOfDay(for: $0.date) })
        days.formUnion(data.sessions.map { Calendar.current.startOfDay(for: $0.date) })
        days.formUnion(data.health.filter {
            $0.waterMl > 0 || $0.steps > 0 || $0.sleepHours > 0 || $0.weightKg != nil
        }.map { Calendar.current.startOfDay(for: $0.date) })
        return days
    }

    var streak: Int {
        HealthLogic.streak(activeDays: activeDays, today: Date())
    }

    var bestStreak: Int { HealthLogic.bestStreak(activeDays: activeDays) }

    var streakCalendar: [HealthLogic.StreakDay] {
        HealthLogic.streakCalendar(activeDays: activeDays, today: Date())
    }

    var weekActivity: [HealthLogic.DayActivity] {
        HealthLogic.weekActivity(meals: data.meals, sessions: data.sessions,
                                 health: data.health, ending: Date())
    }

    var weekSummary: HealthLogic.WeekSummary {
        HealthLogic.weekSummary(days: weekActivity, sessions: data.sessions,
                                ending: Date())
    }

    var sleepSummary: HealthLogic.SleepSummary {
        HealthLogic.sleepSummary(health: data.health)
    }

    var hydration: HealthLogic.HydrationState {
        HealthLogic.hydrationState(
            waterMl: health(on: Date())?.waterMl ?? 0,
            goalMl: profile.waterGoalMl,
            hour: Calendar.current.component(.hour, from: Date()))
    }

    var achievements: [HealthLogic.Achievement] {
        HealthLogic.achievements(meals: data.meals, sessions: data.sessions,
                                 health: data.health, profile: profile,
                                 today: Date())
    }

    var suggestedWorkout: HealthLogic.WorkoutSuggestion? {
        HealthLogic.suggestedWorkout(workouts: allWorkouts,
                                     sessions: data.sessions, today: Date())
    }

    // MARK: - Mutations

    func completeOnboarding(profile: Profile) {
        data.profile = profile
        data.hasCompletedOnboarding = true
        save()
    }

    func updateProfile(_ profile: Profile) {
        data.profile = profile
        save()
    }

    func addMeal(food: FoodItem, slot: MealSlot, servings: Double, date: Date = Date()) {
        let entry = MealEntry(
            date: date, slot: slot, foodID: food.id, name: food.name,
            servings: servings, kcal: food.kcal * servings,
            protein: food.protein * servings, carbs: food.carbs * servings,
            fat: food.fat * servings)
        data.meals.append(entry)
        save()
    }

    func addCustomMeal(name: String, slot: MealSlot, kcal: Double,
                       protein: Double, carbs: Double, fat: Double) {
        data.meals.append(MealEntry(date: Date(), slot: slot, foodID: nil,
                                    name: name, servings: 1, kcal: kcal,
                                    protein: protein, carbs: carbs, fat: fat))
        save()
    }

    func deleteMeal(_ meal: MealEntry) {
        data.meals.removeAll { $0.id == meal.id }
        save()
    }

    func toggleFavorite(foodID: String) {
        if data.favoriteFoodIDs.contains(foodID) {
            data.favoriteFoodIDs.removeAll { $0 == foodID }
        } else {
            data.favoriteFoodIDs.append(foodID)
        }
        save()
    }

    func addCustomFood(_ food: FoodItem) {
        data.customFoods.insert(food, at: 0)
        save()
    }

    func logSession(_ session: WorkoutSession) {
        data.sessions.append(session)
        save()
    }

    func addCustomWorkout(_ workout: WorkoutTemplate) {
        data.customWorkouts.insert(workout, at: 0)
        save()
    }

    func upsertHealth(_ entry: HealthEntry) {
        if let index = data.health.firstIndex(where: {
            Calendar.current.isDate($0.date, inSameDayAs: entry.date)
        }) {
            data.health[index] = entry
        } else {
            data.health.append(entry)
        }
        if let weight = entry.weightKg, var current = data.profile {
            current.weightKg = weight
            data.profile = current
        }
        save()
    }

    func addWater(ml: Double) {
        var entry = health(on: Date()) ?? HealthEntry(date: Date())
        entry.waterMl = min(6000, max(0, entry.waterMl + ml))
        upsertHealth(entry)
    }

    func updateReminder(_ reminder: Reminder) {
        if let index = data.reminders.firstIndex(where: { $0.id == reminder.id }) {
            data.reminders[index] = reminder
        }
        save()
    }

    // MARK: - Export / import / delete

    func exportJSON() -> String {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let raw = try? encoder.encode(data),
              let text = String(data: raw, encoding: .utf8) else {
            return "{}"
        }
        return text
    }

    func importJSON(_ text: String) -> Bool {
        guard let raw = text.data(using: .utf8) else { return false }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let decoded = try? decoder.decode(AppData.self, from: raw) else {
            lastError = "That import text could not be read as Vitalis data."
            return false
        }
        data = decoded
        save()
        return true
    }

    func deleteAll() {
        NotificationService.cancelAll()
        data = .empty
        save()
    }

    /// Explicit, flagged sample dataset for demos. Never loaded silently.
    func loadSampleData() {
        data = SampleData.make()
        save()
    }
}

enum SampleData {
    static func make(now: Date = Date()) -> AppData {
        let cal = Calendar.current
        func daysAgo(_ n: Int, hour: Int = 9) -> Date {
            let base = cal.date(byAdding: .day, value: -n, to: now) ?? now
            return cal.date(bySettingHour: hour, minute: 0, second: 0, of: base) ?? base
        }
        var profile = Profile()
        profile.name = "Sample"
        profile.age = 31
        profile.sex = .female
        profile.heightCm = 168
        profile.weightKg = 64.5
        profile.activity = .moderate
        profile.goal = .maintain
        profile.waterGoalMl = HealthLogic.waterGoalMl(weightKg: 64.5)

        let foods = Dictionary(uniqueKeysWithValues: FoodDatabase.all.map { ($0.id, $0) })
        func meal(_ day: Int, _ slot: MealSlot, _ id: String, _ servings: Double) -> MealEntry? {
            guard let food = foods[id] else { return nil }
            return MealEntry(date: daysAgo(day, hour: slot == .breakfast ? 8 : slot == .lunch ? 13 : 19),
                             slot: slot, foodID: food.id, name: food.name,
                             servings: servings, kcal: food.kcal * servings,
                             protein: food.protein * servings,
                             carbs: food.carbs * servings, fat: food.fat * servings)
        }
        let meals = [
            meal(0, .breakfast, "oats", 1), meal(0, .breakfast, "banana", 1),
            meal(0, .lunch, "chicken", 1), meal(0, .lunch, "rice", 1),
            meal(0, .snack, "greek-yogurt", 1),
            meal(1, .breakfast, "egg", 2), meal(1, .lunch, "salmon", 1),
            meal(1, .dinner, "lentils", 1),
            meal(2, .breakfast, "greek-yogurt", 1), meal(2, .lunch, "tofu", 1),
            meal(2, .dinner, "quinoa", 1),
            meal(3, .breakfast, "oats", 1), meal(3, .lunch, "tuna", 1)
        ].compactMap { $0 }

        let sessions = [
            WorkoutSession(date: daysAgo(0, hour: 7), workoutName: "Dawn Strength",
                           focus: "Full body", minutes: 38, estimatedKcal: 260,
                           completedSets: 18, totalSets: 18),
            WorkoutSession(date: daysAgo(2, hour: 18), workoutName: "Upper Pulse",
                           focus: "Upper body", minutes: 32, estimatedKcal: 210,
                           completedSets: 17, totalSets: 17),
            WorkoutSession(date: daysAgo(4, hour: 7), workoutName: "Core at Dawn",
                           focus: "Core", minutes: 18, estimatedKcal: 95,
                           completedSets: 12, totalSets: 12)
        ]

        let health = (0..<14).map { offset in
            HealthEntry(date: daysAgo(offset),
                        weightKg: 65.6 - Double(13 - offset) * 0.08,
                        waterMl: offset == 0 ? 1500 : 2100,
                        steps: 6800 + (13 - offset) * 220,
                        sleepHours: 7.2, energy: 4, restingHeartRate: 62,
                        note: offset == 0 ? "Sample entry" : "")
        }

        return AppData(profile: profile, meals: meals, sessions: sessions,
                       health: health, reminders: AppData.defaultReminders(),
                       customWorkouts: [], customFoods: [],
                       favoriteFoodIDs: ["greek-yogurt", "chicken"],
                       hasCompletedOnboarding: true, isSampleData: true)
    }
}
