import Foundation

enum WorkoutProgressionService {
    /// Suggests the next load only when the user recorded that the prior
    /// session was comfortably completed. The current value always remains
    /// editable in the workout screen.
    static func suggestedWeights(in logs: [WorkoutLog]) -> [String: Double] {
        var suggestions: [String: Double] = [:]
        let completedLogs = logs
            .filter { $0.endDate != nil }
            .sorted { $0.startDate > $1.startDate }

        for log in completedLogs {
            let exerciseIDs = Set(log.completedSets.map(\.exerciseId))
            for exerciseID in exerciseIDs where suggestions[exerciseID] == nil {
                let sets = log.completedSets
                    .filter { $0.exerciseId == exerciseID && $0.isCompleted && $0.weightKg > 0 }
                    .sorted { $0.setIndex < $1.setIndex }
                guard let current = sets.first?.weightKg else { continue }
                suggestions[exerciseID] = nextWeight(from: current, sets: sets)
            }
        }
        return suggestions
    }

    static func nextWeight(from currentWeight: Double, sets: [SetLog]) -> Double {
        guard !sets.isEmpty else { return currentWeight }

        let reachedTopOfRange = sets.allSatisfy { $0.repsCompleted >= $0.targetRepsMax }
        let effortRecorded = sets.allSatisfy { $0.repsInReserve != nil }
        let hasTwoOrMoreRepsInReserve = sets.allSatisfy { ($0.repsInReserve ?? 0) >= 2 }
        if reachedTopOfRange && effortRecorded && hasTwoOrMoreRepsInReserve {
            return currentWeight + increment(for: currentWeight)
        }

        let missedMinimum = sets.contains { $0.repsCompleted < $0.targetRepsMin && ($0.repsInReserve ?? 1) == 0 }
        if missedMinimum {
            return max(0, (currentWeight * 0.95 * 2).rounded() / 2)
        }
        return currentWeight
    }

    static func increment(for weightKg: Double) -> Double {
        weightKg < 20 ? 1 : 2.5
    }
}
