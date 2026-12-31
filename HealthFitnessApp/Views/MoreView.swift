// MoreView.swift — profile, settings (units/theme), reminders,
// export/import/delete-all, privacy and disclaimer.

import SwiftUI

struct MoreView: View {
    @Environment(HealthStore.self) private var store

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 12) {
                        CircularIconBadge(symbol: "figure.arms.open",
                                          diameter: 52, iconSize: 24,
                                          foreground: Palette.lime,
                                          background: Palette.pine)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(store.profile.name.isEmpty ? "Vitalis" : store.profile.name)
                                .font(.headline)
                            Text("\(store.profile.goal.label) - "
                                 + HealthLogic.weightLabel(kg: store.profile.weightKg,
                                                           units: store.profile.units))
                                .font(.subheadline).foregroundStyle(.secondary)
                            if store.data.isSampleData { SampleBadge() }
                        }
                    }
                    .padding(.vertical, 4)
                }
                Section("You") {
                    NavigationLink {
                        ProfileSettingsView()
                    } label: {
                        AlignedIconLabel(title: "Profile and goals",
                                         symbol: "person.crop.circle",
                                         color: Palette.moss)
                    }
                    NavigationLink {
                        RemindersView()
                    } label: {
                        AlignedIconLabel(title: "Reminders", symbol: "bell.fill",
                                         color: Palette.amber,
                                         showsBadge: true)
                    }
                    NavigationLink {
                        HealthLogView()
                    } label: {
                        AlignedIconLabel(title: "Health log",
                                         symbol: "heart.text.square.fill",
                                         color: Palette.coral)
                    }
                    NavigationLink {
                        AchievementsView()
                    } label: {
                        AlignedIconLabel(title: "Achievements", symbol: "trophy.fill",
                                         color: Palette.amber)
                    }
                }
                Section("App") {
                    NavigationLink {
                        SettingsView()
                    } label: {
                        AlignedIconLabel(title: "Settings: units and theme",
                                         symbol: "gearshape.fill",
                                         color: Palette.pine)
                    }
                    NavigationLink {
                        DataView()
                    } label: {
                        AlignedIconLabel(title: "Your data: export, import, delete",
                                         symbol: "externaldrive.fill",
                                         color: Palette.sky)
                    }
                }
                Section("About") {
                    NavigationLink {
                        PrivacyView()
                    } label: {
                        AlignedIconLabel(title: "Privacy", symbol: "lock.shield.fill",
                                         color: Palette.moss)
                    }
                    NavigationLink {
                        DisclaimerView()
                    } label: {
                        AlignedIconLabel(title: "Health disclaimer",
                                         symbol: "cross.case.fill",
                                         color: Palette.coral)
                    }
                    LabeledContent("App", value: "Vitalis (placeholder name)")
                    LabeledContent("Version", value: "1.0.0")
                }
                Section {
                    PulseDivider()
                        .listRowBackground(Color.clear)
                }
            }
            .scrollContentBackground(.hidden)
            .background(DawnBackground())
            .navigationTitle("More")
        }
    }
}

struct ProfileSettingsView: View {
    @Environment(HealthStore.self) private var store
    @State private var profile = Profile()
    @State private var loaded = false
    @State private var useOverride = false
    @State private var overrideText = ""
    @State private var saved = false

    var body: some View {
        Form {
            Section("Profile") {
                TextField("Name", text: $profile.name)
                Stepper(value: $profile.age, in: 13...100) {
                    stepperLabel("Age", "\(profile.age)", valueWidth: 40)
                }
                Picker("Sex", selection: $profile.sex) {
                    ForEach(Sex.allCases) { Text($0.label).tag($0) }
                }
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
            }
            Section("Goals") {
                Picker("Activity", selection: $profile.activity) {
                    ForEach(ActivityLevel.allCases) { Text($0.label).tag($0) }
                }
                Picker("Goal", selection: $profile.goal) {
                    ForEach(Goal.allCases) { Text($0.label).tag($0) }
                }
                Toggle("Custom calorie goal", isOn: $useOverride)
                if useOverride {
                    TextField("kcal per day", text: $overrideText)
                        .keyboardType(.numberPad)
                }
                Text("Estimated goal: "
                     + "\(Int(HealthLogic.calorieGoal(profile: previewProfile).rounded())) kcal/day")
                    .font(.subheadline.weight(.semibold))
                    .stableNumericText()
                    .foregroundStyle(Palette.moss)
                    .contentTransition(.identity)
                    .transaction { $0.animation = nil }
                SliderValueRow(
                    title: "Water goal", value: $profile.waterGoalMl,
                    range: 1000...4500, step: 100,
                    valueLabel: HealthLogic.waterLabel(
                        ml: profile.waterGoalMl, units: profile.units),
                    valueWidth: 104, tint: Palette.sky)
            }
            Section {
                Button(saved ? "Saved" : "Save profile") {
                    store.updateProfile(previewProfile)
                    withAnimation(.easeInOut(duration: 0.3)) { saved = true }
                }
                .buttonStyle(.borderedProminent)
                .tint(Palette.pine)
            }
        }
        .navigationTitle("Profile and goals")
        .onChange(of: profile) { _, _ in if saved { saved = false } }
        .onChange(of: overrideText) { _, _ in if saved { saved = false } }
        .onAppear {
            guard !loaded else { return }
            loaded = true
            profile = store.profile
            useOverride = profile.calorieGoalOverride != nil
            overrideText = profile.calorieGoalOverride.map { String(Int($0)) } ?? ""
        }
    }

    private var previewProfile: Profile {
        var copy = profile
        copy.calorieGoalOverride = useOverride ? Double(overrideText) : nil
        return copy
    }
}

struct SettingsView: View {
    @Environment(HealthStore.self) private var store

    var body: some View {
        Form {
            Section("Appearance") {
                Picker("Theme", selection: appearanceBinding) {
                    ForEach(AppearanceMode.allCases) { mode in
                        Text(mode.label).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                Text("Auto follows your local clock: dawn day from 06:00, "
                     + "ink-green night from 19:00. Day and Night pin the theme.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Section("Units") {
                Picker("Units", selection: unitsBinding) {
                    ForEach(UnitSystem.allCases) { units in
                        Text(units == .metric ? "Metric" : "Imperial").tag(units)
                    }
                }
                .pickerStyle(.segmented)
                Text("Metric uses kg and cm; imperial uses lb and inches.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Section("Sample data") {
                if store.data.isSampleData {
                    AlignedIconLabel(title: "Sample placeholder data is loaded.",
                                     symbol: "person.crop.circle",
                                     color: Palette.amber)
                    Button("Delete sample data and start fresh", role: .destructive) {
                        store.deleteAll()
                    }
                } else {
                    Button("Load sample data (placeholder)") {
                        store.loadSampleData()
                    }
                    Text("Replaces current data with a flagged demo dataset "
                         + "so every screen can be explored.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("Settings")
    }

    private var appearanceBinding: Binding<AppearanceMode> {
        Binding(get: { store.profile.appearance },
                set: { mode in
                    var profile = store.profile
                    profile.appearance = mode
                    store.updateProfile(profile)
                })
    }

    private var unitsBinding: Binding<UnitSystem> {
        Binding(get: { store.profile.units },
                set: { units in
                    var profile = store.profile
                    profile.units = units
                    store.updateProfile(profile)
                })
    }
}

struct RemindersView: View {
    @Environment(HealthStore.self) private var store
    @State private var permissionNote: String?

    var body: some View {
        List {
            Section {
                Text("Reminders are local notifications on this phone only. "
                     + "Permission is asked when you turn one on.")
                    .font(.footnote).foregroundStyle(.secondary)
                if let permissionNote {
                    HStack(alignment: .center, spacing: 10) {
                        CircularIconBadge(symbol: "bell.slash.fill",
                                          diameter: 28, iconSize: 13,
                                          foreground: Palette.coral,
                                          background: Palette.coral.opacity(0.14))
                        Text(permissionNote)
                    }
                    .font(.footnote).foregroundStyle(Palette.coral)
                }
            }
            ForEach(store.data.reminders) { reminder in
                Section(reminder.kind) {
                    Toggle(reminder.title, isOn: binding(for: reminder))
                    DatePicker("Time", selection: timeBinding(for: reminder),
                               displayedComponents: .hourAndMinute)
                        .disabled(!reminder.enabled)
                }
            }
        }
        .navigationTitle("Reminders")
    }

    private func current(_ reminder: Reminder) -> Reminder {
        store.data.reminders.first { $0.id == reminder.id } ?? reminder
    }

    private func binding(for reminder: Reminder) -> Binding<Bool> {
        Binding(get: { current(reminder).enabled },
                set: { enabled in
                    var updated = current(reminder)
                    updated.enabled = enabled
                    store.updateReminder(updated)
                    if enabled {
                        Task {
                            let granted = await NotificationService.requestPermission()
                            if granted {
                                NotificationService.schedule(updated)
                                permissionNote = nil
                            } else {
                                var off = updated
                                off.enabled = false
                                store.updateReminder(off)
                                permissionNote = "Notifications are off for Vitalis "
                                    + "in iPhone Settings, so reminders will not appear."
                            }
                        }
                    } else {
                        NotificationService.schedule(updated)
                    }
                })
    }

    private func timeBinding(for reminder: Reminder) -> Binding<Date> {
        Binding(get: {
                    let live = current(reminder)
                    return Calendar.current.date(bySettingHour: live.hour,
                                                 minute: live.minute,
                                                 second: 0, of: Date()) ?? Date()
                },
                set: { date in
                    var updated = current(reminder)
                    updated.hour = Calendar.current.component(.hour, from: date)
                    updated.minute = Calendar.current.component(.minute, from: date)
                    store.updateReminder(updated)
                    NotificationService.schedule(updated)
                })
    }
}

struct DataView: View {
    @Environment(HealthStore.self) private var store
    @State private var importText = ""
    @State private var confirmDelete = false
    @State private var importResult: String?

    var body: some View {
        Form {
            Section("Export") {
                Text("Your data lives only on this phone. Export a JSON "
                     + "copy to back it up or move it.")
                    .font(.footnote).foregroundStyle(.secondary)
                ShareLink(item: store.exportJSON()) {
                    AlignedIconLabel(title: "Share export (JSON)",
                                     symbol: "square.and.arrow.up",
                                     color: Palette.moss)
                }
            }
            Section("Import") {
                TextField("Paste exported Vitalis JSON", text: $importText,
                          axis: .vertical)
                    .lineLimit(4...8)
                    .font(.caption.monospaced())
                Button("Import and replace current data") {
                    if store.importJSON(importText) {
                        NotificationService.cancelAll()
                        for reminder in store.data.reminders where reminder.enabled {
                            NotificationService.schedule(reminder)
                        }
                        importResult = "Import complete."
                    } else {
                        importResult = "That text could not be read as Vitalis data."
                    }
                }
                .disabled(importText.trimmingCharacters(in: .whitespaces).isEmpty)
                if let importResult {
                    Text(importResult).font(.footnote).foregroundStyle(.secondary)
                }
            }
            Section("Delete") {
                Button("Delete all my data", role: .destructive) {
                    confirmDelete = true
                }
                Text("Removes profile, food diary, workouts, health log and "
                     + "reminders from this phone. This cannot be undone.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Your data")
        .confirmationDialog("Delete all Vitalis data?",
                            isPresented: $confirmDelete,
                            titleVisibility: .visible) {
            Button("Delete everything", role: .destructive) {
                NotificationService.cancelAll()
                store.deleteAll()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Export first if you might want this data again.")
        }
    }
}

struct PrivacyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 10) {
                    CircularIconBadge(symbol: "lock.shield.fill",
                                      diameter: 34, iconSize: 16,
                                      foreground: Palette.moss,
                                      background: Palette.moss.opacity(0.14))
                    Text("Private by design")
                }
                .font(.title3.weight(.bold))
                Text("Vitalis has no account and no server. Your profile, food "
                     + "diary, workouts and health log are stored only on "
                     + "this phone, in the app's private storage.")
                Text("Nothing is uploaded, sold, or shared. There are no ads "
                     + "and no tracking. Reminders are local notifications "
                     + "scheduled on the device.")
                Text("You can export everything as JSON, import it back, or "
                     + "delete all data at any time from More, then Your data. "
                     + "Deleting the app also deletes its data.")
                Text("Sample data, when loaded, is placeholder demo data and "
                     + "is flagged in the app. It never leaves the phone.")
                PulseDivider()
                DisclaimerText()
            }
            .padding()
        }
        .background(DawnBackground())
        .navigationTitle("Privacy")
    }
}

struct DisclaimerView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 10) {
                    CircularIconBadge(symbol: "cross.case.fill",
                                      diameter: 34, iconSize: 16,
                                      foreground: Palette.coral,
                                      background: Palette.coral.opacity(0.14))
                    Text("Health disclaimer")
                }
                .font(.title3.weight(.bold))
                Text("Vitalis is a general wellness and tracking tool. Calorie, "
                     + "BMI, BMR, TDEE, macro and workout-energy figures are "
                     + "estimates based on standard formulas and typical food "
                     + "values; they are not medical advice, diagnosis, or "
                     + "treatment.")
                Text("Talk to a qualified health professional before changing "
                     + "your diet, exercise routine, or any treatment, and "
                     + "stop exercising and seek care if you feel pain, "
                     + "dizziness, or shortness of breath.")
                Text("If you have an eating disorder or a history of one, "
                     + "calorie tracking may not be appropriate for you; "
                     + "please discuss it with a professional first.")
                PulseDivider()
            }
            .padding()
        }
        .background(DawnBackground())
        .navigationTitle("Health disclaimer")
    }
}
