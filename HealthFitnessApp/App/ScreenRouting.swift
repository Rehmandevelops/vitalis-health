// ScreenRouting.swift — DEBUG-only launch-argument screen routing,
// mirroring Flow. Lets the cloud-Mac screenshot run (ci/build_ios.sh +
// ci/screens.txt) open every screen directly, e.g. `-screen player`,
// with flagged sample data in a throwaway folder. Normal use never
// sees sample data.

import Foundation

enum ScreenRoute: String, CaseIterable {
    case today, food, workouts, progress, more
    case onboarding, addmeal, barcode, workoutdetail, player
    case customworkout, healthlog, reminders, settings, data
    case privacy, disclaimer, achievements

    static var current: ScreenRoute? {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        guard let index = args.firstIndex(of: "-screen"),
              index + 1 < args.count else { return nil }
        return ScreenRoute(rawValue: args[index + 1].lowercased())
        #else
        return nil
        #endif
    }

    var tabIndex: Int? {
        switch self {
        case .today: return 0
        case .food: return 1
        case .workouts: return 2
        case .progress: return 3
        case .more: return 4
        default: return nil
        }
    }
}

#if DEBUG
extension HealthStore {
    static func screenshotSample() -> HealthStore {
        HealthStore(
            directory: FileManager.default.temporaryDirectory
                .appendingPathComponent("VitalisScreenshotSample", isDirectory: true),
            seededData: SampleData.make())
    }
}
#endif
