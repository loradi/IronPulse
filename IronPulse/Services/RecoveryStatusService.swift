import Foundation

enum RecoveryStatusService {
    static func recentlyTrainedMuscleGroups(
        in logs: [WorkoutLog],
        catalog: [Exercise],
        within interval: TimeInterval = 48 * 60 * 60,
        now: Date = Date()
    ) -> [MuscleGroup] {
        let cutoff = now.addingTimeInterval(-interval)
        let exercisesByID = Dictionary(uniqueKeysWithValues: catalog.map { ($0.id, $0) })
        var groups = Set<MuscleGroup>()

        for log in logs where (log.endDate ?? .distantPast) >= cutoff {
            for set in log.completedSets where set.isCompleted {
                guard let exercise = exercisesByID[set.exerciseId] else { continue }
                groups.insert(exercise.muscleGroup)
                groups.formUnion(exercise.secondaryMuscles)
            }
        }

        return MuscleGroup.allCases.filter { groups.contains($0) }
    }
}
