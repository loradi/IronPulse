#if canImport(ActivityKit)
import ActivityKit
import Foundation

struct WorkoutLiveActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var currentExerciseName: String
        var completedSets: Int
        var totalSets: Int
        var isResting: Bool
    }

    var workoutID: UUID
    var title: String
    var startedAt: Date
}
#endif
