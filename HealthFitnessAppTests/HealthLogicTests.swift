import XCTest
@testable import HealthFitnessApp

final class HealthLogicTests: XCTestCase {

    // MARK: BMI
    func testBMIKnownValue() {
        XCTAssertEqual(HealthLogic.bmi(weightKg: 70, heightCm: 175), 22.857, accuracy: 0.01)
    }
    func testBMIInvalidInputIsZero() {
        XCTAssertEqual(HealthLogic.bmi(weightKg: 0, heightCm: 175), 0)
        XCTAssertEqual(HealthLogic.bmi(weightKg: 70, heightCm: 0), 0)
    }
    func testBMICategories() {
        XCTAssertEqual(HealthLogic.bmiCategory(17), "Underweight")
        XCTAssertEqual(HealthLogic.bmiCategory(22), "Healthy range")
        XCTAssertEqual(HealthLogic.bmiCategory(27), "Overweight")
        XCTAssertEqual(HealthLogic.bmiCategory(32), "Obese range")
    }

    // MARK: BMR / TDEE / goal
    func testBMRMale() {
        XCTAssertEqual(HealthLogic.bmr(weightKg: 80, heightCm: 180, age: 30, sex: .male),
                       1780, accuracy: 0.01)
    }
    func testBMRFemale() {
        XCTAssertEqual(HealthLogic.bmr(weightKg: 60, heightCm: 165, age: 30, sex: .female),
                       1320.25, accuracy: 0.01)
    }
    func testBMROtherIsBetween() {
        let male = HealthLogic.bmr(weightKg: 70, heightCm: 170, age: 30, sex: .male)
        let female = HealthLogic.bmr(weightKg: 70, heightCm: 170, age: 30, sex: .female)
        let other = HealthLogic.bmr(weightKg: 70, heightCm: 170, age: 30, sex: .other)
        XCTAssertTrue(other < male && other > female)
    }
    func testTDEEScalesWithActivity() {
        XCTAssertEqual(HealthLogic.tdee(bmr: 1600, activity: .sedentary), 1920, accuracy: 0.01)
        XCTAssertEqual(HealthLogic.tdee(bmr: 1600, activity: .moderate), 2480, accuracy: 0.01)
        XCTAssertTrue(HealthLogic.tdee(bmr: 1600, activity: .athlete)
                      > HealthLogic.tdee(bmr: 1600, activity: .light))
    }
    func testCalorieGoalAdjustments() {
        XCTAssertEqual(HealthLogic.calorieGoal(tdee: 2400, goal: .lose), 1950)
        XCTAssertEqual(HealthLogic.calorieGoal(tdee: 2400, goal: .maintain), 2400)
        XCTAssertEqual(HealthLogic.calorieGoal(tdee: 2400, goal: .gain), 2700)
    }
    func testCalorieGoalFloor() {
        XCTAssertEqual(HealthLogic.calorieGoal(tdee: 1400, goal: .lose), 1200)
    }
    func testProfileCalorieGoalOverrideWins() {
        var profile = Profile()
        profile.calorieGoalOverride = 2100
        XCTAssertEqual(HealthLogic.calorieGoal(profile: profile), 2100)
    }

    // MARK: Macros
    func testMacroTargetsSumNearCalories() {
        let targets = HealthLogic.macroTargets(calories: 2200, weightKg: 70, goal: .maintain)
        let total = HealthLogic.caloriesFromMacros(protein: targets.protein,
                                                   carbs: targets.carbs, fat: targets.fat)
        XCTAssertEqual(total, 2200, accuracy: 1)
    }
    func testMacroProteinByGoal() {
        let gain = HealthLogic.macroTargets(calories: 2800, weightKg: 70, goal: .gain)
        let maintain = HealthLogic.macroTargets(calories: 2200, weightKg: 70, goal: .maintain)
        XCTAssertEqual(gain.protein, 140, accuracy: 0.01)
        XCTAssertEqual(maintain.protein, 112, accuracy: 0.01)
    }
    func testMacroTargetsZeroCalories() {
        let targets = HealthLogic.macroTargets(calories: 0, weightKg: 70, goal: .lose)
        XCTAssertEqual(targets.protein, 0)
        XCTAssertEqual(targets.carbs, 0)
        XCTAssertEqual(targets.fat, 0)
    }
    func testCaloriesFromMacros() {
        XCTAssertEqual(HealthLogic.caloriesFromMacros(protein: 10, carbs: 10, fat: 10), 170)
    }
    func testMacroSharesSumToOne() {
        let shares = HealthLogic.macroShares(protein: 100, carbs: 200, fat: 60)
        XCTAssertEqual(shares.protein + shares.carbs + shares.fat, 1, accuracy: 0.001)
    }
    func testMacroSharesZero() {
        let shares = HealthLogic.macroShares(protein: 0, carbs: 0, fat: 0)
        XCTAssertEqual(shares.protein, 0)
    }

    // MARK: Streak
    private func day(_ offset: Int, from base: Date) -> Date {
        Calendar.current.date(byAdding: .day, value: offset, to: base) ?? base
    }
    func testStreakEndingToday() {
        let today = Date()
        let days: Set<Date> = [day(0, from: today), day(-1, from: today), day(-2, from: today)]
        XCTAssertEqual(HealthLogic.streak(activeDays: days, today: today), 3)
    }
    func testStreakEndingYesterdayStillCounts() {
        let today = Date()
        let days: Set<Date> = [day(-1, from: today), day(-2, from: today)]
        XCTAssertEqual(HealthLogic.streak(activeDays: days, today: today), 2)
    }
    func testStreakBrokenByGap() {
        let today = Date()
        let days: Set<Date> = [day(0, from: today), day(-2, from: today)]
        XCTAssertEqual(HealthLogic.streak(activeDays: days, today: today), 1)
    }
    func testStreakEmpty() {
        XCTAssertEqual(HealthLogic.streak(activeDays: [], today: Date()), 0)
    }
    func testStreakStaleIsZero() {
        let today = Date()
        XCTAssertEqual(HealthLogic.streak(activeDays: [day(-5, from: today)], today: today), 0)
    }

    // MARK: Helpers
    func testFractionClamps() {
        XCTAssertEqual(HealthLogic.fraction(50, of: 100), 0.5)
        XCTAssertEqual(HealthLogic.fraction(150, of: 100), 1)
        XCTAssertEqual(HealthLogic.fraction(-5, of: 100), 0)
        XCTAssertEqual(HealthLogic.fraction(50, of: 0), 0)
    }
    func testWaterGoalBounds() {
        XCTAssertEqual(HealthLogic.waterGoalMl(weightKg: 70), 2310, accuracy: 0.01)
        XCTAssertEqual(HealthLogic.waterGoalMl(weightKg: 30), 1500)
        XCTAssertEqual(HealthLogic.waterGoalMl(weightKg: 200), 4000)
        XCTAssertEqual(HealthLogic.waterGoalMl(weightKg: 0), 2000)
    }
    func testWorkoutKcal() {
        XCTAssertTrue(HealthLogic.workoutKcal(minutes: 30, weightKg: 70) > 0)
        XCTAssertEqual(HealthLogic.workoutKcal(minutes: 0, weightKg: 70), 0)
    }
    func testResolvedIsNight() {
        XCTAssertFalse(HealthLogic.resolvedIsNight(mode: .auto, hour: 9))
        XCTAssertTrue(HealthLogic.resolvedIsNight(mode: .auto, hour: 22))
        XCTAssertTrue(HealthLogic.resolvedIsNight(mode: .auto, hour: 5))
        XCTAssertFalse(HealthLogic.resolvedIsNight(mode: .day, hour: 23))
        XCTAssertTrue(HealthLogic.resolvedIsNight(mode: .night, hour: 10))
    }
    func testUnitConversionsRoundTrip() {
        XCTAssertEqual(HealthLogic.lbToKg(HealthLogic.kgToLb(70)), 70, accuracy: 0.001)
        XCTAssertEqual(HealthLogic.inchesToCm(HealthLogic.cmToInches(180)), 180, accuracy: 0.001)
        XCTAssertEqual(HealthLogic.weightLabel(kg: 70, units: .metric), "70.0 kg")
        XCTAssertTrue(HealthLogic.heightLabel(cm: 180, units: .imperial).contains("ft"))
    }

    // MARK: Food search / barcode
    func testSearchFoods() {
        let results = HealthLogic.searchFoods("yogurt", in: FoodDatabase.all)
        XCTAssertEqual(results.map { $0.id }, ["greek-yogurt"])
        XCTAssertEqual(HealthLogic.searchFoods("", in: FoodDatabase.all).count,
                       FoodDatabase.all.count)
        XCTAssertTrue(HealthLogic.searchFoods("zzzz", in: FoodDatabase.all).isEmpty)
    }
    func testSearchByCategory() {
        let results = HealthLogic.searchFoods("protein", in: FoodDatabase.all)
        XCTAssertTrue(results.count >= 4)
    }
    func testBarcodeLookup() {
        let food = HealthLogic.food(forBarcode: "100000000003", in: FoodDatabase.all)
        XCTAssertEqual(food?.id, "greek-yogurt")
        XCTAssertNil(HealthLogic.food(forBarcode: "999", in: FoodDatabase.all))
        XCTAssertNil(HealthLogic.food(forBarcode: "", in: FoodDatabase.all))
    }
    func testCatalogueSanity() {
        XCTAssertTrue(FoodDatabase.all.count >= 25)
        XCTAssertEqual(Set(FoodDatabase.all.map { $0.id }).count, FoodDatabase.all.count)
        XCTAssertTrue(WorkoutLibrary.all.allSatisfy { !$0.exercises.isEmpty })
    }
    func testSampleDataIsFlagged() {
        let sample = SampleData.make()
        XCTAssertTrue(sample.isSampleData)
        XCTAssertTrue(sample.hasCompletedOnboarding)
        XCTAssertFalse(sample.meals.isEmpty)
    }

    // MARK: Widgets data
    func testBestStreak() {
        let today = Date()
        let days: Set<Date> = [day(0, from: today), day(-1, from: today),
                               day(-4, from: today), day(-5, from: today),
                               day(-6, from: today)]
        XCTAssertEqual(HealthLogic.bestStreak(activeDays: days), 3)
        XCTAssertEqual(HealthLogic.bestStreak(activeDays: []), 0)
    }
    func testStreakCalendarShape() {
        let today = Date()
        let calendar = HealthLogic.streakCalendar(
            activeDays: [today], count: 7, today: today)
        XCTAssertEqual(calendar.count, 7)
        XCTAssertTrue(calendar.last?.isToday ?? false)
        XCTAssertTrue(calendar.last?.isActive ?? false)
        XCTAssertFalse(calendar.first?.isActive ?? true)
        XCTAssertTrue(calendar.allSatisfy { !$0.weekdayLabel.isEmpty })
    }
    func testWeekActivityAndSummary() {
        let today = Date()
        let meals = [MealEntry(date: today, slot: .lunch, foodID: nil,
                               name: "Test", servings: 1, kcal: 600,
                               protein: 40, carbs: 50, fat: 20)]
        let sessions = [WorkoutSession(date: today, workoutName: "Dawn Strength",
                                       focus: "Full body", minutes: 38,
                                       estimatedKcal: 260, completedSets: 18,
                                       totalSets: 18)]
        let health = [HealthEntry(date: today, waterMl: 1500, steps: 8000)]
        let days = HealthLogic.weekActivity(meals: meals, sessions: sessions,
                                            health: health, ending: today)
        XCTAssertEqual(days.count, 7)
        XCTAssertEqual(days.last?.kcal, 600)
        XCTAssertEqual(days.last?.workoutMinutes, 38)
        XCTAssertEqual(days.last?.steps, 8000)
        XCTAssertTrue(days.last?.isActive ?? false)
        let summary = HealthLogic.weekSummary(days: days, sessions: sessions,
                                              ending: today)
        XCTAssertEqual(summary.activeDays, 1)
        XCTAssertEqual(summary.workouts, 1)
        XCTAssertEqual(summary.averageKcal, 600)
        XCTAssertEqual(summary.totalSteps, 8000)
    }
    func testWaterGlasses() {
        var glasses = HealthLogic.waterGlasses(waterMl: 0, goalMl: 2000)
        XCTAssertEqual(glasses.filled, 0)
        XCTAssertEqual(glasses.total, 8)
        glasses = HealthLogic.waterGlasses(waterMl: 750, goalMl: 2000)
        XCTAssertEqual(glasses.filled, 3)
        glasses = HealthLogic.waterGlasses(waterMl: 2600, goalMl: 2000)
        XCTAssertEqual(glasses.filled, glasses.total)
        glasses = HealthLogic.waterGlasses(waterMl: 500, goalMl: 0)
        XCTAssertEqual(glasses.total, 1)
    }
    func testHydrationStatePace() {
        let behind = HealthLogic.hydrationState(waterMl: 250, goalMl: 2400,
                                                hour: 18)
        XCTAssertTrue(behind.isBehindPace)
        XCTAssertEqual(behind.statusLabel, "Behind today's pace")
        let done = HealthLogic.hydrationState(waterMl: 2400, goalMl: 2400,
                                              hour: 18)
        XCTAssertEqual(done.statusLabel, "Goal reached")
        XCTAssertEqual(done.remainingMl, 0)
        let morning = HealthLogic.hydrationState(waterMl: 0, goalMl: 2400,
                                                 hour: 7)
        XCTAssertFalse(morning.isBehindPace)
        XCTAssertEqual(morning.statusLabel, "No water logged yet")
    }
    func testSleepSummary() {
        let empty = HealthLogic.sleepSummary(health: [])
        XCTAssertEqual(empty.nightsLogged, 0)
        let today = Date()
        let health = [
            HealthEntry(date: today, sleepHours: 8),
            HealthEntry(date: day(-1, from: today), sleepHours: 6),
            HealthEntry(date: day(-2, from: today), sleepHours: 0)
        ]
        let summary = HealthLogic.sleepSummary(health: health)
        XCTAssertEqual(summary.latestHours, 8)
        XCTAssertEqual(summary.averageHours, 7, accuracy: 0.01)
        XCTAssertEqual(summary.nightsLogged, 2)
        XCTAssertEqual(summary.label, "Well rested")
        XCTAssertEqual(summary.fractionOfGoal, 1)
    }
    func testSuggestedWorkoutFirstTime() {
        let suggestion = HealthLogic.suggestedWorkout(
            workouts: WorkoutLibrary.all, sessions: [], today: Date())
        XCTAssertEqual(suggestion?.workout.id, "dawn-strength")
        XCTAssertEqual(suggestion?.reason, "A good first session")
    }
    func testSuggestedWorkoutRecoveryAfterTrainingToday() {
        let sessions = [WorkoutSession(date: Date(), workoutName: "Dawn Strength",
                                       focus: "Full body", minutes: 38,
                                       estimatedKcal: 260, completedSets: 18,
                                       totalSets: 18)]
        let suggestion = HealthLogic.suggestedWorkout(
            workouts: WorkoutLibrary.all, sessions: sessions, today: Date())
        XCTAssertEqual(suggestion?.workout.focus, "Mobility")
    }
    func testSuggestedWorkoutAvoidsLastFocus() {
        let today = Date()
        let sessions = [WorkoutSession(date: day(-1, from: today),
                                       workoutName: "Upper Pulse",
                                       focus: "Upper body", minutes: 32,
                                       estimatedKcal: 210, completedSets: 17,
                                       totalSets: 17)]
        let suggestion = HealthLogic.suggestedWorkout(
            workouts: WorkoutLibrary.all, sessions: sessions, today: today)
        XCTAssertNotEqual(suggestion?.workout.focus, "Upper body")
        XCTAssertNotEqual(suggestion?.workout.name, "Upper Pulse")
    }
    func testSuggestedWorkoutEmptyLibrary() {
        XCTAssertNil(HealthLogic.suggestedWorkout(workouts: [], sessions: [],
                                                  today: Date()))
    }
    func testAchievementsEmptyLogsAllLocked() {
        let badges = HealthLogic.achievements(meals: [], sessions: [],
                                              health: [], profile: Profile(),
                                              today: Date())
        XCTAssertEqual(badges.count, 13)
        XCTAssertTrue(badges.allSatisfy { !$0.unlocked })
        XCTAssertEqual(Set(badges.map { $0.id }).count, badges.count)
    }
    func testAchievementsUnlockFromLogs() {
        let today = Date()
        let meals = (0..<3).map { offset in
            MealEntry(date: day(-offset, from: today), slot: .lunch,
                      foodID: nil, name: "Test", servings: 1, kcal: 2000,
                      protein: 200, carbs: 200, fat: 60)
        }
        let sessions = [WorkoutSession(date: today, workoutName: "Dawn Strength",
                                       focus: "Full body", minutes: 38,
                                       estimatedKcal: 260, completedSets: 18,
                                       totalSets: 18)]
        let health = [HealthEntry(date: today, waterMl: 3000, steps: 12000,
                                  sleepHours: 8)]
        var profile = Profile()
        profile.waterGoalMl = 2400
        let badges = HealthLogic.achievements(meals: meals, sessions: sessions,
                                              health: health, profile: profile,
                                              today: today)
        let unlocked = Set(badges.filter { $0.unlocked }.map { $0.id })
        XCTAssertTrue(unlocked.contains("first-meal"))
        XCTAssertTrue(unlocked.contains("first-workout"))
        XCTAssertTrue(unlocked.contains("streak-3"))
        XCTAssertTrue(unlocked.contains("protein-day"))
        XCTAssertTrue(unlocked.contains("water-day"))
        XCTAssertTrue(unlocked.contains("sleep-7"))
        XCTAssertTrue(unlocked.contains("steps-10k"))
        XCTAssertFalse(unlocked.contains("workouts-10"))
        let streakBadge = badges.first { $0.id == "streak-7" }
        XCTAssertEqual(streakBadge?.progressLabel, "3 of 7")
    }
    func testHeightLabelNoTwelveInches() {
        // 182.88 cm is exactly 6 ft; rounding must carry, never "5 ft 12 in".
        XCTAssertEqual(HealthLogic.heightLabel(cm: 182.88, units: .imperial),
                       "6 ft 0 in")
        XCTAssertFalse(HealthLogic.heightLabel(cm: 180, units: .imperial)
            .contains("12 in"))
    }
    func testBMICategoryZeroIsNotSet() {
        XCTAssertEqual(HealthLogic.bmiCategory(0), "Not set")
    }
}
