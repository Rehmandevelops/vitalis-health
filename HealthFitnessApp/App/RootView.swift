import SwiftUI

/// Tabs: Today / Food / Workouts / Progress / More. Each tab owns its
/// own NavigationStack. RootView owns the tab bar, onboarding gate,
/// store error alert, and DEBUG screenshot routing.
struct RootView: View {
    @Environment(HealthStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showError = false
    @State private var selectedTab = 0

    private var screenshotRoute: ScreenRoute? {
        if let route = ScreenRoute.current, route.tabIndex == nil {
            return route
        }
        return nil
    }

    var body: some View {
        Group {
            if let route = screenshotRoute {
                routedScreen(route)
            } else if store.isOnboarded {
                TabView(selection: $selectedTab) {
                    TodayView(selectedTab: $selectedTab).tabEntrance()
                        .tabItem { Label("Today", systemImage: "sunrise.fill") }
                        .tag(0)
                    FoodView().tabEntrance()
                        .tabItem { Label("Food", systemImage: "fork.knife") }
                        .tag(1)
                    WorkoutsView().tabEntrance()
                        .tabItem {
                            Label("Workouts",
                                  systemImage: "figure.strengthtraining.traditional")
                        }
                        .tag(2)
                    ProgressView().tabEntrance()
                        .tabItem { Label("Progress", systemImage: "chart.line.uptrend.xyaxis") }
                        .tag(3)
                    MoreView().tabEntrance()
                        .tabItem { Label("More", systemImage: "ellipsis.circle.fill") }
                        .tag(4)
                }
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.25),
                           value: selectedTab)
                .onAppear {
                    if let tab = ScreenRoute.current?.tabIndex {
                        selectedTab = tab
                    }
                }
                .tint(Palette.moss)
                .tabBarBackgroundVisible()
            } else {
                OnboardingView()
            }
        }
        .animation(reduceMotion ? nil : .default, value: store.isOnboarded)
        .alert("Something went wrong", isPresented: $showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(store.lastError ?? "Please try again.")
        }
        .onChange(of: store.lastError) { _, newValue in
            if newValue != nil { showError = true }
        }
        .onAppear {
            // Surface a load-time error (onChange never fires for the
            // value the store started with).
            if store.lastError != nil { showError = true }
        }
    }
}

private extension View {
    /// Material tab-bar background, always visible.
    /// `toolbarBackgroundVisibility` is iOS 18+; on iOS 17 (deployment
    /// target) `toolbarBackground` alone gives the same visible look.
    @ViewBuilder
    func tabBarBackgroundVisible() -> some View {
        if #available(iOS 18.0, *) {
            self.toolbarBackground(.regularMaterial, for: .tabBar)
                .toolbarBackgroundVisibility(.visible, for: .tabBar)
        } else {
            self.toolbarBackground(.regularMaterial, for: .tabBar)
        }
    }
}

extension RootView {
    @ViewBuilder
    func routedScreen(_ route: ScreenRoute) -> some View {
        switch route {
        case .onboarding:
            OnboardingView()
        case .addmeal:
            NavigationStack { AddMealView() }
        case .barcode:
            NavigationStack { BarcodeView() }
        case .workoutdetail:
            NavigationStack {
                if let first = WorkoutLibrary.all.first {
                    WorkoutDetailView(workout: first)
                }
            }
        case .player:
            NavigationStack {
                if let first = WorkoutLibrary.all.first {
                    WorkoutPlayerView(workout: first)
                }
            }
        case .customworkout:
            NavigationStack { CustomWorkoutView() }
        case .healthlog:
            NavigationStack { HealthLogView() }
        case .reminders:
            NavigationStack { RemindersView() }
        case .settings:
            NavigationStack { SettingsView() }
        case .data:
            NavigationStack { DataView() }
        case .privacy:
            NavigationStack { PrivacyView() }
        case .disclaimer:
            NavigationStack { DisclaimerView() }
        case .achievements:
            NavigationStack { AchievementsView() }
        case .today, .food, .workouts, .progress, .more:
            EmptyView() // tab routes never reach here
        }
    }
}
