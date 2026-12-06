import Foundation

#if os(iOS) && canImport(ActivityKit)
import ActivityKit

@MainActor
final class WorkoutLiveActivityManager {
    static let shared = WorkoutLiveActivityManager()

    private var activity: Activity<WorkoutLiveActivityAttributes>?

    private init() {}

    func startOrUpdate(for log: WorkoutLog, exerciseName: String?, isResting: Bool) {
        let state = contentState(for: log, exerciseName: exerciseName, isResting: isResting)

        if let activity = activity(for: log.id) {
            self.activity = activity
            update(activity, with: state)
            return
        }

        let attributes = WorkoutLiveActivityAttributes(
            workoutID: log.id,
            title: String(
                localized: "workout.live_activity_title",
                defaultValue: "Entrenamiento en curso",
                bundle: AppLanguage.current.bundle,
                locale: AppLanguage.current.locale
            ),
            startedAt: log.startDate
        )

        Task { [weak self] in
            do {
                let activity = try Activity.request(
                    attributes: attributes,
                    content: ActivityContent(state: state, staleDate: nil),
                    pushType: nil
                )
                self?.activity = activity
            } catch {
                // Live Activities can be disabled by the user or unavailable on this device.
            }
        }
    }

    func end(for workoutID: UUID) {
        guard let activity = activity(for: workoutID) else { return }
        self.activity = nil

        Task {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }

    private func activity(for workoutID: UUID) -> Activity<WorkoutLiveActivityAttributes>? {
        if let activity, activity.attributes.workoutID == workoutID {
            return activity
        }
        return Activity<WorkoutLiveActivityAttributes>.activities.first {
            $0.attributes.workoutID == workoutID
        }
    }

    private func update(
        _ activity: Activity<WorkoutLiveActivityAttributes>,
        with state: WorkoutLiveActivityAttributes.ContentState
    ) {
        Task {
            await activity.update(ActivityContent(state: state, staleDate: nil))
        }
    }

    private func contentState(
        for log: WorkoutLog,
        exerciseName: String?,
        isResting: Bool
    ) -> WorkoutLiveActivityAttributes.ContentState {
        WorkoutLiveActivityAttributes.ContentState(
            currentExerciseName: exerciseName ?? log.dayTitle,
            completedSets: log.completedSets.filter(\.isCompleted).count,
            totalSets: log.completedSets.count,
            isResting: isResting
        )
    }
}
#else
@MainActor
final class WorkoutLiveActivityManager {
    static let shared = WorkoutLiveActivityManager()

    private init() {}

    func startOrUpdate(for log: WorkoutLog, exerciseName: String?, isResting: Bool) {}
    func end(for workoutID: UUID) {}
}
#endif
