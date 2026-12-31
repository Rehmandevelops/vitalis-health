import SwiftUI

@main
struct HealthFitnessAppApp: App {
    @State private var store: HealthStore = {
        #if DEBUG
        // Screenshot runs only: `-screen <name>` uses flagged sample data.
        if ScreenRoute.current != nil {
            return HealthStore.screenshotSample()
        }
        #endif
        return HealthStore()
    }()
    /// Ticks every minute so Auto appearance crosses dawn/night live.
    @State private var now = Date()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isNight: Bool {
        HealthLogic.resolvedIsNight(
            mode: store.profile.appearance,
            hour: Calendar.current.component(.hour, from: now))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                // Auto follows the local clock (day 06:00-18:59, night
                // otherwise); Day and Night pin the theme.
                .preferredColorScheme(isNight ? .dark : .light)
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.6), value: isNight)
                .task {
                    while !Task.isCancelled {
                        try? await Task.sleep(for: .seconds(60))
                        now = Date()
                    }
                }
        }
    }
}
