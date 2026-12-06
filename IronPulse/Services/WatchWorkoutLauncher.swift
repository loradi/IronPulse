import Foundation
import HealthKit

/// Starts the companion on Apple Watch with a real HealthKit workout session.
/// HealthKit is the supported path for waking a Watch workout from the iPhone.
enum WatchWorkoutLauncher {
    static func startStrengthWorkout() {
        guard HKHealthStore.isHealthDataAvailable() else { return }

        let configuration = HKWorkoutConfiguration()
        configuration.activityType = .traditionalStrengthTraining
        configuration.locationType = .indoor

        HKHealthStore().startWatchApp(with: configuration) { _, _ in }
    }
}
