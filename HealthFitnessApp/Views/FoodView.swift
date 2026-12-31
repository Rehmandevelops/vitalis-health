// FoodView.swift — food diary, searchable database with drawn plate
// art, add-meal flow, custom food, and barcode entry state.

import SwiftUI

struct FoodView: View {
    @Environment(HealthStore.self) private var store
    @State private var showAddMeal = false
    @State private var showBarcode = false

    private var totals: (kcal: Double, protein: Double, carbs: Double, fat: Double) {
        store.totals(on: Date())
    }
    private var calorieGoal: Double { HealthLogic.calorieGoal(profile: store.profile) }
    private var macros: HealthLogic.MacroTargets {
        HealthLogic.macroTargets(calories: calorieGoal,
                                 weightKg: store.profile.weightKg,
                                 goal: store.profile.goal)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            ViewThatFits(in: .horizontal) {
                                HStack(alignment: .firstTextBaseline) {
                                    kcalHeadline
                                    Spacer()
                                    if store.data.isSampleData { SampleBadge() }
                                }
                                VStack(alignment: .leading, spacing: 6) {
                                    kcalHeadline
                                    if store.data.isSampleData { SampleBadge() }
                                }
                            }
                            MacroBar(label: "Protein", grams: totals.protein,
                                     target: macros.protein, color: Palette.amber)
                            MacroBar(label: "Carbs", grams: totals.carbs,
                                     target: macros.carbs, color: Palette.lime)
                            MacroBar(label: "Fat", grams: totals.fat,
                                     target: macros.fat, color: Palette.coral)
                            Text("Nutrition values are typical estimates.")
                                .font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                    HStack(spacing: 12) {
                        Button {
                            showAddMeal = true
                        } label: {
                            HStack(alignment: .center, spacing: 7) {
                                CircularIconBadge(symbol: "plus", diameter: 22,
                                                  iconSize: 11, weight: .bold,
                                                  foreground: Palette.pine,
                                                  background: .white)
                                Text("Add meal")
                            }
                            .frame(maxWidth: .infinity, minHeight: 28,
                                   alignment: .center)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Palette.pine)
                        Button {
                            showBarcode = true
                        } label: {
                            HStack(alignment: .center, spacing: 7) {
                                CentredSymbol(symbol: "barcode.viewfinder",
                                              size: 16, frameSize: 22)
                                Text("Barcode")
                            }
                            .frame(maxWidth: .infinity, minHeight: 28,
                                   alignment: .center)
                        }
                        .buttonStyle(.bordered)
                        .tint(Palette.pine)
                    }
                    ForEach(Array(MealSlot.allCases.enumerated()), id: \.element.id) { index, slot in
                        slotCard(slot).cardEntrance(index + 2)
                    }
                    PulseDivider()
                    DisclaimerText()
                }
                .padding()
            }
            .background(DawnBackground())
            .navigationTitle("Food")
            .sheet(isPresented: $showAddMeal) {
                NavigationStack { AddMealView() }.sheetPolish()
            }
            .sheet(isPresented: $showBarcode) {
                NavigationStack { BarcodeView() }.sheetPolish()
            }
        }
    }

    private var kcalHeadline: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text("\(Int(totals.kcal.rounded()))")
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .stableNumericText()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text("of \(Int(calorieGoal.rounded())) kcal")
                .stableNumericText()
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }

    private func slotCard(_ slot: MealSlot) -> some View {
        let meals = store.meals(on: Date()).filter { $0.slot == slot }
        return Card {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .center, spacing: 10) {
                    CircularIconBadge(symbol: slot.symbol, diameter: 28,
                                      iconSize: 13, foreground: Palette.moss,
                                      background: Palette.moss.opacity(0.14))
                    Text(slot.label).font(.headline)
                    Spacer()
                    Text("\(Int(meals.reduce(0) { $0 + $1.kcal }.rounded())) kcal")
                        .font(.subheadline)
                        .stableNumericText()
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .frame(minWidth: 76, alignment: .trailing)
                }
                if meals.isEmpty {
                    Text("Nothing logged for \(slot.label.lowercased()) yet.")
                        .font(.subheadline).foregroundStyle(.secondary)
                } else {
                    ForEach(meals) { meal in
                        HStack(spacing: 10) {
                            if let foodID = meal.foodID,
                               let food = store.allFoods.first(where: { $0.id == foodID }) {
                                FoodArtView(food: food, size: 40)
                            } else {
                                CircularIconBadge(symbol: "fork.knife",
                                                  diameter: 40, iconSize: 17,
                                                  foreground: Palette.moss,
                                                  background: Palette.moss.opacity(0.12))
                            }
                            VStack(alignment: .leading, spacing: 1) {
                                Text(meal.name).font(.subheadline.weight(.semibold))
                                    .lineLimit(2)
                                Text("P \(Int(meal.protein.rounded()))g - "
                                     + "C \(Int(meal.carbs.rounded()))g - "
                                     + "F \(Int(meal.fat.rounded()))g")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("\(Int(meal.kcal.rounded()))")
                                .font(.subheadline)
                                .stableNumericText()
                                .lineLimit(1)
                                .frame(minWidth: 44, alignment: .trailing)
                            CircularIconButton(
                                symbol: "trash",
                                label: "Delete \(meal.name)",
                                diameter: 36, iconSize: 15,
                                foreground: Palette.coral,
                                background: Palette.coral.opacity(0.12)) {
                                store.deleteMeal(meal)
                            }
                        }
                    }
                }
            }
        }
    }
}

struct AddMealView: View {
    @Environment(HealthStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var slot: MealSlot = .breakfast
    @State private var selected: FoodItem?
    @State private var servings: Double = 1
    @State private var showCustom = false

    private var results: [FoodItem] {
        HealthLogic.searchFoods(query, in: store.allFoods)
    }

    var body: some View {
        List {
            Section("Meal") {
                Picker("Meal", selection: $slot) {
                    ForEach(MealSlot.allCases) { item in
                        Text(item.label).tag(item)
                    }
                }
                .pickerStyle(.segmented)
            }
            if let food = selected {
                Section("Selected") {
                    HStack(spacing: 12) {
                        FoodArtView(food: food, size: 64)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(food.name).font(.headline)
                            Text("\(food.serving) - \(Int(food.kcal.rounded())) kcal")
                                .font(.subheadline).foregroundStyle(.secondary)
                            Text("P \(Int(food.protein.rounded()))g - "
                                 + "C \(Int(food.carbs.rounded()))g - "
                                 + "F \(Int(food.fat.rounded()))g - "
                                 + "Fiber \(Int(food.fiber.rounded()))g")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Stepper(value: $servings, in: 0.5...6, step: 0.5) {
                        stepperLabel("Servings",
                                     String(format: "%.1f", servings),
                                     valueWidth: 40)
                    }
                    Text("Total: \(Int((food.kcal * servings).rounded())) kcal")
                        .font(.subheadline.weight(.semibold))
                        .stableNumericText()
                    Button("Add to \(slot.label)") {
                        store.addMeal(food: food, slot: slot, servings: servings)
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Palette.pine)
                }
            }
            Section("Food database") {
                if results.isEmpty {
                    Text("No foods match. Try another search or add a custom food.")
                        .foregroundStyle(.secondary)
                }
                ForEach(results) { food in
                    HStack(spacing: 12) {
                        Button {
                            withAnimation(.easeInOut(duration: 0.25)) {
                                selected = food
                            }
                        } label: {
                            HStack(spacing: 12) {
                                FoodArtView(food: food, size: 48)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(food.name)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                        .multilineTextAlignment(.leading)
                                    Text("\(food.category) - \(food.serving)")
                                        .font(.caption).foregroundStyle(.secondary)
                                        .multilineTextAlignment(.leading)
                                    Text("\(Int(food.kcal.rounded())) kcal")
                                        .font(.caption.weight(.semibold))
                                        .stableNumericText()
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 8)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.pressable)
                        CircularIconButton(
                            symbol: store.data.favoriteFoodIDs.contains(food.id)
                                ? "star.fill" : "star",
                            label: "Favorite \(food.name)",
                            diameter: 36, iconSize: 16,
                            foreground: Palette.amber,
                            background: Palette.amber.opacity(0.14)) {
                            store.toggleFavorite(foodID: food.id)
                        }
                        CircularIconButton(
                            symbol: "plus",
                            label: "Add \(food.name)",
                            diameter: 36, iconSize: 15, weight: .bold,
                            foreground: .white,
                            background: Palette.pine) {
                            withAnimation(.easeInOut(duration: 0.25)) {
                                selected = food
                            }
                        }
                    }
                }
            }
            Section {
                Button("Add custom food") { showCustom = true }
            }
        }
        .searchable(text: $query, prompt: "Search foods")
        .navigationTitle("Add meal")
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
        }
        .sheet(isPresented: $showCustom) {
            NavigationStack { CustomFoodView(slot: slot) }
                .sheetPolish(detents: [.medium, .large])
        }
    }
}

struct CustomFoodView: View {
    @Environment(HealthStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    var slot: MealSlot
    @State private var name = ""
    @State private var kcal = ""
    @State private var protein = ""
    @State private var carbs = ""
    @State private var fat = ""

    var body: some View {
        Form {
            Section("Custom food") {
                TextField("Name", text: $name)
                TextField("Calories (kcal)", text: $kcal).keyboardType(.decimalPad)
                TextField("Protein (g)", text: $protein).keyboardType(.decimalPad)
                TextField("Carbs (g)", text: $carbs).keyboardType(.decimalPad)
                TextField("Fat (g)", text: $fat).keyboardType(.decimalPad)
            }
            Section {
                Button("Save and add to \(slot.label)") {
                    let food = FoodItem(
                        id: "custom-\(UUID().uuidString)",
                        name: name.trimmingCharacters(in: .whitespaces),
                        category: "Custom", serving: "1 serving",
                        kcal: max(0, Double(kcal) ?? 0),
                        protein: max(0, Double(protein) ?? 0),
                        carbs: max(0, Double(carbs) ?? 0),
                        fat: max(0, Double(fat) ?? 0),
                        fiber: 0, hue: 0.3, symbol: "fork.knife", barcode: "")
                    store.addCustomFood(food)
                    store.addMeal(food: food, slot: slot, servings: 1)
                    dismiss()
                }
                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .navigationTitle("Custom food")
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
        }
    }
}

/// Barcode state: drawn scanner frame plus manual code entry against
/// the local catalogue. Camera scanning needs a device build with a
/// camera permission string; demo codes are placeholder catalogue
/// codes (try 100000000003), not real retail products.
struct BarcodeView: View {
    @Environment(HealthStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var code = ""
    @State private var slot: MealSlot = .snack
    @State private var searched = false

    private var found: FoodItem? {
        HealthLogic.food(forBarcode: code, in: store.allFoods)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 24)
                        .fill(Palette.ink)
                        .frame(height: 220)
                    VStack(spacing: 14) {
                        CentredSymbol(symbol: "barcode.viewfinder",
                                      size: 56, weight: .regular,
                                      frameSize: 80)
                            .foregroundStyle(Palette.lime)
                        PulseLine()
                            .stroke(Palette.coral, lineWidth: 2)
                            .frame(width: 200, height: 30)
                        Text("Point the camera at a barcode, or type the code below.")
                            .font(.footnote)
                            .foregroundStyle(.white.opacity(0.8))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                }
                Card {
                    VStack(alignment: .leading, spacing: 12) {
                        TextField("Barcode number", text: $code)
                            .keyboardType(.numberPad)
                            .textFieldStyle(.roundedBorder)
                        Picker("Meal", selection: $slot) {
                            ForEach(MealSlot.allCases) { item in
                                Text(item.label).tag(item)
                            }
                        }
                        .pickerStyle(.segmented)
                        Button("Look up code") {
                            withAnimation(.easeInOut(duration: 0.3)) {
                                searched = true
                            }
                        }
                            .buttonStyle(.borderedProminent)
                            .tint(Palette.pine)
                        if searched {
                            if let food = found {
                                HStack(spacing: 12) {
                                    FoodArtView(food: food, size: 56)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(food.name).font(.headline)
                                        Text("\(food.serving) - \(Int(food.kcal.rounded())) kcal")
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Button("Add to \(slot.label)") {
                                    store.addMeal(food: food, slot: slot, servings: 1)
                                    dismiss()
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(Palette.pine)
                            } else {
                                HStack(alignment: .center, spacing: 10) {
                                    CircularIconBadge(
                                        symbol: "questionmark",
                                        diameter: 28, iconSize: 13,
                                        weight: .bold,
                                        foreground: Palette.amber,
                                        background: Palette.amber.opacity(0.16))
                                    Text("No catalogue food matches that code. "
                                         + "Demo codes look like 100000000003.")
                                }
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                Text("Camera scanning is not active in this build; manual "
                     + "entry checks the same local catalogue.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            .padding()
        }
        .background(DawnBackground())
        .navigationTitle("Barcode")
        .onChange(of: code) { _, _ in searched = false }
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
        }
    }
}
