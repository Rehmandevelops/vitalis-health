// Catalogue.swift — built-in food database and workout library.
// Nutrition values are typical approximate values for demo purposes,
// labelled as estimates in the UI. Food visuals are drawn in-app
// (DesignSystem.FoodArtView); no photography is copied from anywhere.
// Barcodes are placeholder catalogue codes for the demo scanner state.

import Foundation

enum FoodDatabase {
    static let all: [FoodItem] = [
        food("oats", "Rolled oats", "Breakfast", "40 g bowl", 154, 5.3, 27, 2.6, 4, 0.11, "leaf.fill", "100000000001"),
        food("egg", "Boiled egg", "Breakfast", "1 large egg", 78, 6.3, 0.6, 5.3, 0, 0.13, "circle.fill", "100000000002"),
        food("greek-yogurt", "Greek yogurt", "Dairy", "170 g pot", 100, 17, 6, 0.7, 0, 0.58, "cup.and.saucer.fill", "100000000003"),
        food("banana", "Banana", "Fruit", "1 medium", 105, 1.3, 27, 0.4, 3.1, 0.14, "leaf.fill", "100000000004"),
        food("apple", "Apple", "Fruit", "1 medium", 95, 0.5, 25, 0.3, 4.4, 0.98, "leaf.fill", "100000000005"),
        food("avocado", "Avocado", "Fruit", "1 half", 120, 1.5, 6.4, 11, 5, 0.32, "leaf.fill", "100000000006"),
        food("chicken", "Grilled chicken breast", "Protein", "150 g", 248, 46, 0, 5.4, 0, 0.08, "flame.fill", "100000000007"),
        food("salmon", "Baked salmon", "Protein", "140 g fillet", 290, 34, 0, 16, 0, 0.03, "fish.fill", "100000000008"),
        food("tuna", "Tuna in water", "Protein", "145 g can", 170, 37, 0, 1.5, 0, 0.55, "fish.fill", "100000000009"),
        food("tofu", "Firm tofu", "Protein", "150 g", 117, 12, 3, 7, 1.5, 0.16, "square.fill", "100000000010"),
        food("lentils", "Cooked lentils", "Legumes", "200 g bowl", 230, 18, 40, 0.8, 16, 0.07, "circle.grid.3x3.fill", "100000000011"),
        food("chickpeas", "Chickpeas", "Legumes", "165 g bowl", 270, 15, 45, 4.2, 12, 0.12, "circle.grid.3x3.fill", "100000000012"),
        food("rice", "Cooked basmati rice", "Grains", "200 g bowl", 260, 5.4, 57, 0.6, 0.8, 0.13, "circle.grid.2x2.fill", "100000000013"),
        food("quinoa", "Cooked quinoa", "Grains", "185 g bowl", 222, 8, 39, 3.6, 5, 0.12, "circle.grid.2x2.fill", "100000000014"),
        food("bread", "Wholemeal bread", "Grains", "1 slice", 81, 4, 14, 1.1, 1.9, 0.09, "square.fill", "100000000015"),
        food("pasta", "Cooked pasta", "Grains", "200 g bowl", 316, 11, 62, 1.8, 3.6, 0.13, "hurricane", "100000000016"),
        food("broccoli", "Broccoli", "Vegetables", "150 g", 51, 4.2, 10, 0.6, 3.9, 0.33, "leaf.fill", "100000000017"),
        food("spinach", "Spinach salad", "Vegetables", "100 g bowl", 23, 2.9, 3.6, 0.4, 2.2, 0.35, "leaf.fill", "100000000018"),
        food("sweet-potato", "Sweet potato", "Vegetables", "150 g", 129, 2.4, 30, 0.2, 4.5, 0.06, "carrot.fill", "100000000019"),
        food("carrot", "Carrots", "Vegetables", "100 g", 41, 0.9, 10, 0.2, 2.8, 0.07, "carrot.fill", "100000000020"),
        food("milk", "Whole milk", "Dairy", "250 ml glass", 155, 8, 12, 8, 0, 0.58, "cup.and.saucer.fill", "100000000021"),
        food("cheese", "Cheddar cheese", "Dairy", "30 g slice", 121, 7.5, 0.1, 10, 0, 0.12, "triangle.fill", "100000000022"),
        food("almonds", "Almonds", "Snacks", "30 g handful", 174, 6.4, 6.5, 15, 3.6, 0.08, "circle.fill", "100000000023"),
        food("peanut-butter", "Peanut butter", "Snacks", "2 tbsp", 188, 8, 6, 16, 1.9, 0.09, "circle.fill", "100000000024"),
        food("protein-shake", "Protein shake", "Drinks", "330 ml bottle", 160, 25, 9, 2, 1, 0.75, "waterbottle.fill", "100000000025"),
        food("orange-juice", "Orange juice", "Drinks", "250 ml glass", 112, 1.7, 26, 0.5, 0.5, 0.08, "cup.and.saucer.fill", "100000000026"),
        food("coffee", "Black coffee", "Drinks", "240 ml cup", 2, 0.3, 0, 0, 0, 0.07, "cup.and.saucer.fill", "100000000027"),
        food("dates", "Medjool dates", "Fruit", "3 dates", 200, 1.3, 54, 0.1, 4.8, 0.06, "circle.fill", "100000000028"),
        food("hummus", "Hummus", "Snacks", "60 g pot", 166, 4.8, 8.4, 13, 3.6, 0.12, "circle.fill", "100000000029"),
        food("granola-bar", "Oat granola bar", "Snacks", "1 bar", 190, 4, 29, 7, 3, 0.1, "rectangle.fill", "100000000030")
    ]

    private static func food(_ id: String, _ name: String, _ category: String,
                             _ serving: String, _ kcal: Double, _ protein: Double,
                             _ carbs: Double, _ fat: Double, _ fiber: Double,
                             _ hue: Double, _ symbol: String,
                             _ barcode: String) -> FoodItem {
        FoodItem(id: id, name: name, category: category, serving: serving,
                 kcal: kcal, protein: protein, carbs: carbs, fat: fat,
                 fiber: fiber, hue: hue, symbol: symbol, barcode: barcode)
    }

    static var categories: [String] {
        Array(Set(all.map { $0.category })).sorted()
    }
}

enum WorkoutLibrary {
    static let all: [WorkoutTemplate] = [
        WorkoutTemplate(
            id: "dawn-strength", name: "Dawn Strength", focus: "Full body",
            minutes: 38, level: "Intermediate",
            summary: "Compound lifts to wake the whole atlas, steady tempo.",
            exercises: [
                Exercise(name: "Goblet squat", muscle: "Legs", sets: 4, reps: "10 reps", restSeconds: 60),
                Exercise(name: "Push-up", muscle: "Chest", sets: 4, reps: "12 reps", restSeconds: 45),
                Exercise(name: "Bent-over row", muscle: "Back", sets: 4, reps: "10 reps", restSeconds: 60),
                Exercise(name: "Romanian deadlift", muscle: "Glutes", sets: 3, reps: "10 reps", restSeconds: 60),
                Exercise(name: "Plank", muscle: "Core", sets: 3, reps: "40 sec", restSeconds: 30)
            ]),
        WorkoutTemplate(
            id: "upper-pulse", name: "Upper Pulse", focus: "Upper body",
            minutes: 32, level: "Intermediate",
            summary: "Push and pull supersets for chest, back, shoulders and arms.",
            exercises: [
                Exercise(name: "Incline push-up", muscle: "Chest", sets: 4, reps: "12 reps", restSeconds: 45),
                Exercise(name: "One-arm row", muscle: "Back", sets: 4, reps: "10 each side", restSeconds: 45),
                Exercise(name: "Shoulder press", muscle: "Shoulders", sets: 3, reps: "10 reps", restSeconds: 60),
                Exercise(name: "Bicep curl", muscle: "Arms", sets: 3, reps: "12 reps", restSeconds: 40),
                Exercise(name: "Tricep dip", muscle: "Arms", sets: 3, reps: "12 reps", restSeconds: 40)
            ]),
        WorkoutTemplate(
            id: "leg-day", name: "Leg Day Atlas", focus: "Legs",
            minutes: 42, level: "Advanced",
            summary: "Quads, glutes and calves with progressive volume.",
            exercises: [
                Exercise(name: "Back squat", muscle: "Legs", sets: 5, reps: "8 reps", restSeconds: 90),
                Exercise(name: "Walking lunge", muscle: "Legs", sets: 3, reps: "12 each side", restSeconds: 60),
                Exercise(name: "Hip thrust", muscle: "Glutes", sets: 4, reps: "12 reps", restSeconds: 60),
                Exercise(name: "Calf raise", muscle: "Calves", sets: 4, reps: "15 reps", restSeconds: 40)
            ]),
        WorkoutTemplate(
            id: "core-dawn", name: "Core at Dawn", focus: "Core",
            minutes: 18, level: "Beginner",
            summary: "Short morning core circuit, no equipment needed.",
            exercises: [
                Exercise(name: "Dead bug", muscle: "Core", sets: 3, reps: "10 each side", restSeconds: 30),
                Exercise(name: "Side plank", muscle: "Core", sets: 3, reps: "30 sec each", restSeconds: 30),
                Exercise(name: "Glute bridge", muscle: "Glutes", sets: 3, reps: "15 reps", restSeconds: 30),
                Exercise(name: "Bird dog", muscle: "Back", sets: 3, reps: "10 each side", restSeconds: 30)
            ]),
        WorkoutTemplate(
            id: "hiit-pulse", name: "Pulse HIIT", focus: "Cardio",
            minutes: 22, level: "Advanced",
            summary: "Intervals that spike the pulse line, then let it settle.",
            exercises: [
                Exercise(name: "Burpee", muscle: "Full body", sets: 4, reps: "40 sec", restSeconds: 20),
                Exercise(name: "Mountain climber", muscle: "Core", sets: 4, reps: "40 sec", restSeconds: 20),
                Exercise(name: "Jump squat", muscle: "Legs", sets: 4, reps: "40 sec", restSeconds: 20),
                Exercise(name: "High knees", muscle: "Cardio", sets: 4, reps: "40 sec", restSeconds: 20)
            ]),
        WorkoutTemplate(
            id: "mobility-flow", name: "Mobility Flow", focus: "Mobility",
            minutes: 16, level: "Beginner",
            summary: "Slow joint-by-joint mobility for recovery days.",
            exercises: [
                Exercise(name: "Cat-cow", muscle: "Back", sets: 2, reps: "8 reps", restSeconds: 15),
                Exercise(name: "World's greatest stretch", muscle: "Hips", sets: 2, reps: "5 each side", restSeconds: 15),
                Exercise(name: "Deep squat hold", muscle: "Legs", sets: 2, reps: "45 sec", restSeconds: 15),
                Exercise(name: "Thoracic opener", muscle: "Shoulders", sets: 2, reps: "8 reps", restSeconds: 15)
            ])
    ]
}
