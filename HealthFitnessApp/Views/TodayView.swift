// TodayView.swift — dashboard: living body atlas, rings, widget cards
// (streak calendar, water glasses, sleep, body signals, weekly chart,
// next workout, achievements), quick actions and today's food. Every
// widget responds to real logged data; cards enter staggered and all
// motion honours Reduce Motion.

import SwiftUI

struct TodayView: View {
    var selectedTab: Binding<Int> = .constant(0)
    @Environment(HealthStore.self) private var store
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var showAddMeal = false
    @State private var showHealthLog = false
    @State private var showWorkouts = false
    @State private var showBarcode = false
    @State private var showAchievements = false
    @State private var reminderNote: String?

    private var totals: (kcal: Double, protein: Double, carbs: Double, fat: Double) {
        store.totals(on: Date())
    }
    private var calorieGoal: Double { HealthLogic.calorieGoal(profile: store.profile) }
    private var macros: HealthLogic.MacroTargets {
        HealthLogic.macroTargets(calories: calorieGoal,
                                 weightKg: store.profile.weightKg,
                                 goal: store.profile.goal)
    }
    private var waterMl: Double { store.health(on: Date())?.waterMl ?? 0 }
    private var waterReminder: Reminder? {
        store.data.reminders.first { $0.kind == "Water" }
    }
    private var litMuscles: Set<String> {
        let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        var muscles = Set<String>()
        for session in store.data.sessions where session.date >= weekAgo {
            if let template = store.allWorkouts.first(where: { $0.name == session.workoutName }) {
                muscles.formUnion(template.exercises.map { $0.muscle })
            }
        }
        return muscles
    }
    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        let name = store.profile.name
        let hello = hour < 12 ? "Good morning" : (hour < 19 ? "Good afternoon" : "Good evening")
        return name.isEmpty ? hello : "\(hello), \(name)"
    }
    /// Two widget columns normally; one column at accessibility sizes
    /// so text never squeezes vertically.
    private var widgetColumns: [GridItem] {
        dynamicTypeSize >= .accessibility1
            ? [GridItem(.flexible())]
            : [GridItem(.flexible(), spacing: 12), GridItem(.flexible())]
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    header.cardEntrance(0)
                    BodyAtlasView(litMuscles: litMuscles,
                                  energy: HealthLogic.fraction(totals.kcal, of: calorieGoal))
                        .cardEntrance(1)
                    ringsCard.cardEntrance(2)
                    quickLogCard.cardEntrance(3)
                    LazyVGrid(columns: widgetColumns, spacing: 12) {
                        StreakWidget(streak: store.streak,
                                     bestStreak: store.bestStreak,
                                     days: store.streakCalendar)
                        SleepWidget(summary: store.sleepSummary) {
                            showHealthLog = true
                        }
                    }
                    .cardEntrance(4)
                    WaterWidget(waterMl: waterMl,
                                goalMl: store.profile.waterGoalMl,
                                units: store.profile.units,
                                hydration: store.hydration,
                                reminderEnabled: waterReminder?.enabled ?? false,
                                onAddGlass: { store.addWater(ml: 250) },
                                onRemoveGlass: { store.addWater(ml: -250) },
                                onEnableReminder: enableWaterReminder)
                        .cardEntrance(5)
                    if let reminderNote {
                        HStack(alignment: .center, spacing: 10) {
                            CircularIconBadge(symbol: "bell.slash.fill",
                                              diameter: 28, iconSize: 13,
                                              foreground: Palette.coral,
                                              background: Palette.coral.opacity(0.14))
                            Text(reminderNote)
                        }
                        .font(.footnote)
                        .foregroundStyle(Palette.coral)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .transition(.opacity)
                    }
                    WeeklyActivityWidget(days: store.weekActivity,
                                         summary: store.weekSummary,
                                         calorieGoal: calorieGoal)
                        .cardEntrance(6)
                    if let suggestion = store.suggestedWorkout {
                        NextWorkoutWidget(suggestion: suggestion)
                            .cardEntrance(7)
                    }
                    AchievementsWidget(achievements: store.achievements) {
                        showAchievements = true
                    }
                    .cardEntrance(8)
                    BodySignalsWidget(entry: store.health(on: Date()),
                                      units: store.profile.units) {
                        showHealthLog = true
                    }
                    .cardEntrance(9)
                    mealsCard.cardEntrance(10)
                    if store.data.isSampleData { SampleBadge() }
                    DisclaimerText()
                }
                .padding()
                .animation(.easeInOut(duration: 0.3), value: reminderNote)
            }
            .background(DawnBackground())
            .navigationTitle("Today")
            .sheet(isPresented: $showAddMeal) {
                NavigationStack { AddMealView() }.sheetPolish()
            }
            .sheet(isPresented: $showHealthLog) {
                NavigationStack { HealthLogView() }
                    .sheetPolish(detents: [.medium, .large])
            }
            .sheet(isPresented: $showWorkouts) {
                NavigationStack { WorkoutsView(embedded: true) }.sheetPolish()
            }
            .sheet(isPresented: $showBarcode) {
                NavigationStack { BarcodeView() }.sheetPolish()
            }
            .sheet(isPresented: $showAchievements) {
                NavigationStack { AchievementsView() }
                    .sheetPolish(detents: [.medium, .large])
            }
        }
    }

    private func enableWaterReminder() {
        guard var reminder = waterReminder else { return }
        reminder.enabled = true
        store.updateReminder(reminder)
        Task {
            let granted = await NotificationService.requestPermission()
            if granted {
                NotificationService.schedule(reminder)
                reminderNote = nil
            } else {
                var off = reminder
                off.enabled = false
                store.updateReminder(off)
                reminderNote = "Notifications are off for Vitalis in iPhone "
                    + "Settings, so the water reminder will not appear."
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(greeting)
                .font(.title2.weight(.bold))
                .lineLimit(2)
                .minimumScaleFactor(0.85)
            HStack(spacing: 12) {
                IconTextLabel(title: "\(store.streak) day streak",
                              symbol: "flame.fill",
                              iconSize: 15, iconFrame: 20, spacing: 6)
                    .foregroundStyle(Palette.amber)
                Text(Date().formatted(date: .abbreviated, time: .omitted))
                    .foregroundStyle(.secondary)
            }
            .font(.subheadline.weight(.semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var ringsCard: some View {
        Card {
            VStack(spacing: 12) {
                HStack(spacing: 8) {
                    RingView(fraction: HealthLogic.fraction(totals.kcal, of: calorieGoal),
                             color: Palette.lime, label: "Calories",
                             value: "\(Int(totals.kcal.rounded()))")
                    RingView(fraction: HealthLogic.fraction(totals.protein, of: macros.protein),
                             color: Palette.amber, label: "Protein",
                             value: "\(Int(totals.protein.rounded()))g")
                    RingView(fraction: HealthLogic.fraction(waterMl, of: store.profile.waterGoalMl),
                             color: Palette.sky, label: "Water",
                             value: HealthLogic.waterLabel(ml: waterMl, units: store.profile.units))
                }
                Text("\(Int(max(0, calorieGoal - totals.kcal).rounded())) kcal left of "
                     + "\(Int(calorieGoal.rounded())) kcal goal (estimate)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                PulseDivider()
            }
        }
    }

    private var quickLogCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                WidgetHeader(title: "Quick actions", symbol: "bolt.fill",
                             color: Palette.lime, trailing: nil)
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()),
                                    GridItem(.flexible()), GridItem(.flexible())],
                          spacing: 10) {
                    quickButton("Add meal", "fork.knife", Palette.lime) {
                        showAddMeal = true
                    }
                    quickButton("Barcode", "barcode.viewfinder", Palette.moss) {
                        showBarcode = true
                    }
                    quickButton("Water +250", "drop.fill", Palette.sky) {
                        store.addWater(ml: 250)
                    }
                    quickButton("Workout", "figure.strengthtraining.traditional",
                                Palette.amber) {
                        showWorkouts = true
                    }
                    quickButton("Health log", "heart.fill", Palette.coral) {
                        showHealthLog = true
                    }
                    quickButton("Sleep", "moon.zzz.fill", Palette.pine) {
                        showHealthLog = true
                    }
                    quickButton("Badges", "trophy.fill", Palette.amber) {
                        showAchievements = true
                    }
                    quickButton("Food diary", "book.fill", Palette.lime) {
                        selectedTab.wrappedValue = 1
                    }
                }
            }
        }
    }

    private func quickButton(_ title: String, _ symbol: String, _ color: Color,
                             action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                CentredSymbol(symbol: symbol, size: 20, frameSize: 30)
                    .foregroundStyle(color)
                Text(title)
                    .font(.caption.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: 62)
            .padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 14)
                .fill(color.opacity(0.14)))
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(title)
    }

    private var mealsCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                WidgetHeader(title: "Today's food", symbol: "fork.knife",
                             color: Palette.lime,
                             trailing: "\(Int(totals.kcal.rounded())) kcal")
                let meals = store.meals(on: Date())
                if meals.isEmpty {
                    Text("Nothing logged yet. Tap Add meal to start the day.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(meals) { meal in
                        HStack(spacing: 8) {
                            IconTextLabel(title: meal.slot.label,
                                          symbol: meal.slot.symbol,
                                          iconSize: 14, iconFrame: 22,
                                          spacing: 6)
                                .font(.subheadline.weight(.semibold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                                .frame(width: 118, alignment: .leading)
                            Text(meal.name)
                                .lineLimit(1)
                                .truncationMode(.tail)
                            Spacer()
                            Text("\(Int(meal.kcal.rounded())) kcal")
                                .stableNumericText()
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .frame(minWidth: 76, alignment: .trailing)
                                .layoutPriority(1)
                        }
                        .font(.subheadline)
                    }
                }
                MacroBar(label: "Protein", grams: totals.protein,
                         target: macros.protein, color: Palette.amber)
                MacroBar(label: "Carbs", grams: totals.carbs,
                         target: macros.carbs, color: Palette.lime)
                MacroBar(label: "Fat", grams: totals.fat,
                         target: macros.fat, color: Palette.coral)
            }
        }
    }
}

struct OnboardingView: View {
    @Environment(HealthStore.self) private var store
    @State private var profile = Profile()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    BodyAtlasView(litMuscles: ["Chest", "Core", "Legs"], energy: 0.7)
                    Text("Vitalis")
                        .font(.largeTitle.weight(.bold))
                    Text("Your living body atlas at dawn. Food, workouts and "
                         + "progress in one calm, private app. No account, no ads.")
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                    Card {
                        VStack(spacing: 12) {
                            TextField("Your name", text: $profile.name)
                                .textFieldStyle(.roundedBorder)
                            Stepper(value: $profile.age, in: 13...100) {
                                stepperLabel("Age", "\(profile.age)",
                                             valueWidth: 40)
                            }
                            Picker("Sex", selection: $profile.sex) {
                                ForEach(Sex.allCases) { sex in
                                    Text(sex.label).tag(sex)
                                }
                            }
                            .pickerStyle(.segmented)
                            SliderValueRow(
                                title: "Height", value: $profile.heightCm,
                                range: 120...220, step: 1,
                                valueLabel: HealthLogic.heightLabel(
                                    cm: profile.heightCm, units: profile.units),
                                valueWidth: 104, tint: Palette.moss)
                            SliderValueRow(
                                title: "Weight", value: $profile.weightKg,
                                range: 35...200, step: 0.5,
                                valueLabel: HealthLogic.weightLabel(
                                    kg: profile.weightKg, units: profile.units),
                                valueWidth: 96, tint: Palette.moss)
                            Picker("Activity", selection: $profile.activity) {
                                ForEach(ActivityLevel.allCases) { level in
                                    Text(level.label).tag(level)
                                }
                            }
                            Picker("Goal", selection: $profile.goal) {
                                ForEach(Goal.allCases) { goal in
                                    Text(goal.label).tag(goal)
                                }
                            }
                            Picker("Units", selection: $profile.units) {
                                ForEach(UnitSystem.allCases) { units in
                                    Text(units.label).tag(units)
                                }
                            }
                            Text("Estimated goal: "
                                 + "\(Int(HealthLogic.calorieGoal(profile: profile).rounded())) kcal/day")
                                .font(.subheadline.weight(.semibold))
                                .stableNumericText()
                                .foregroundStyle(Palette.moss)
                                .contentTransition(.identity)
                                .transaction { $0.animation = nil }
                        }
                    }
                    Button("Start my atlas") {
                        var finished = profile
                        finished.waterGoalMl = HealthLogic.waterGoalMl(weightKg: profile.weightKg)
                        store.completeOnboarding(profile: finished)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Palette.pine)
                    .controlSize(.large)
                    Button("Explore with sample data") {
                        store.loadSampleData()
                    }
                    .font(.subheadline.weight(.semibold))
                    .buttonStyle(.pressable)
                    Text("Sample data is placeholder demo data, clearly flagged "
                         + "in the app, and can be deleted any time in More.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    DisclaimerText()
                }
                .padding()
            }
            .background(DawnBackground())
            .navigationTitle("Welcome")
        }
    }

}
