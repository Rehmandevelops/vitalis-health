// Models.swift — Vitalis (invented placeholder brand) data model.
// All data is local to the device. No account, no network.

import Foundation

enum AppearanceMode: String, Codable, CaseIterable, Identifiable {
    case auto, day, night
    var id: String { rawValue }
    var label: String {
        switch self {
        case .auto: return "Auto"
        case .day: return "Day"
        case .night: return "Night"
        }
    }
}

enum UnitSystem: String, Codable, CaseIterable, Identifiable {
    case metric, imperial
    var id: String { rawValue }
    var label: String { self == .metric ? "Metric (kg, cm)" : "Imperial (lb, in)" }
}

enum Sex: String, Codable, CaseIterable, Identifiable {
    case female, male, other
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
}

enum ActivityLevel: String, Codable, CaseIterable, Identifiable {
    case sedentary, light, moderate, active, athlete
    var id: String { rawValue }
    var label: String {
        switch self {
        case .sedentary: return "Sedentary"
        case .light: return "Lightly active"
        case .moderate: return "Moderately active"
        case .active: return "Very active"
        case .athlete: return "Athlete"
        }
    }
    var factor: Double {
        switch self {
        case .sedentary: return 1.2
        case .light: return 1.375
        case .moderate: return 1.55
        case .active: return 1.725
        case .athlete: return 1.9
        }
    }
}

enum Goal: String, Codable, CaseIterable, Identifiable {
    case lose, maintain, gain
    var id: String { rawValue }
    var label: String {
        switch self {
        case .lose: return "Lose weight"
        case .maintain: return "Maintain"
        case .gain: return "Gain muscle"
        }
    }
    /// Daily calorie adjustment versus TDEE.
    var calorieAdjustment: Double {
        switch self {
        case .lose: return -450
        case .maintain: return 0
        case .gain: return 300
        }
    }
}

enum MealSlot: String, Codable, CaseIterable, Identifiable {
    case breakfast, lunch, dinner, snack
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
    var symbol: String {
        switch self {
        case .breakfast: return "sunrise.fill"
        case .lunch: return "sun.max.fill"
        case .dinner: return "moon.stars.fill"
        case .snack: return "leaf.fill"
        }
    }
}

struct Profile: Codable, Equatable {
    var name: String = ""
    var age: Int = 30
    var sex: Sex = .other
    var heightCm: Double = 172
    var weightKg: Double = 72
    var activity: ActivityLevel = .moderate
    var goal: Goal = .maintain
    var appearance: AppearanceMode = .auto
    var units: UnitSystem = .metric
    /// When set, overrides the calculated calorie goal.
    var calorieGoalOverride: Double?
    var waterGoalMl: Double = 2400
}

struct FoodItem: Identifiable, Codable, Equatable, Hashable {
    var id: String
    var name: String
    var category: String
    var serving: String
    var kcal: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var fiber: Double
    /// Hue (0...1) for the drawn plate art. No copied food photography.
    var hue: Double
    var symbol: String
    /// Demo barcode (placeholder catalogue code, not a real product).
    var barcode: String
}

struct MealEntry: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var date: Date
    var slot: MealSlot
    var foodID: String?
    var name: String
    var servings: Double
    var kcal: Double
    var protein: Double
    var carbs: Double
    var fat: Double
}

struct Exercise: Identifiable, Codable, Equatable, Hashable {
    var id: UUID = UUID()
    var name: String
    var muscle: String
    var sets: Int
    var reps: String
    var restSeconds: Int
}

struct WorkoutTemplate: Identifiable, Codable, Equatable {
    var id: String
    var name: String
    var focus: String
    var minutes: Int
    var level: String
    var summary: String
    var exercises: [Exercise]
    var isCustom: Bool = false
}

struct WorkoutSession: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var date: Date
    var workoutName: String
    var focus: String
    var minutes: Int
    var estimatedKcal: Double
    var completedSets: Int
    var totalSets: Int
}

struct HealthEntry: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var date: Date
    var weightKg: Double?
    var waterMl: Double = 0
    var steps: Int = 0
    var sleepHours: Double = 0
    var energy: Int = 3
    var restingHeartRate: Int?
    var note: String = ""
}

struct Reminder: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var kind: String
    var hour: Int
    var minute: Int
    var enabled: Bool
}

struct AppData: Codable, Equatable {
    var profile: Profile?
    var meals: [MealEntry] = []
    var sessions: [WorkoutSession] = []
    var health: [HealthEntry] = []
    var reminders: [Reminder] = AppData.defaultReminders()
    var customWorkouts: [WorkoutTemplate] = []
    var customFoods: [FoodItem] = []
    var favoriteFoodIDs: [String] = []
    var hasCompletedOnboarding: Bool = false
    /// True only for the explicitly loaded sample dataset (flagged in UI).
    var isSampleData: Bool = false

    static var empty: AppData { AppData() }

    static func defaultReminders() -> [Reminder] {
        [
            Reminder(title: "Morning weigh-in", kind: "Weight", hour: 7, minute: 30, enabled: false),
            Reminder(title: "Log breakfast", kind: "Food", hour: 9, minute: 0, enabled: false),
            Reminder(title: "Drink water", kind: "Water", hour: 13, minute: 0, enabled: false),
            Reminder(title: "Workout time", kind: "Workout", hour: 18, minute: 0, enabled: false),
            Reminder(title: "Log dinner", kind: "Food", hour: 20, minute: 30, enabled: false)
        ]
    }
}
