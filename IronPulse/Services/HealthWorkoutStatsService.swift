import Foundation

struct HealthWorkoutSummary {
    let workoutCount: Int
    let activeEnergyKcal: Double
    let durationSeconds: Double
    let distanceMeters: Double
}

enum HealthWorkoutStatsService {
    static func summary(for workouts: [HealthWorkout]) -> HealthWorkoutSummary {
        HealthWorkoutSummary(
            workoutCount: workouts.count,
            activeEnergyKcal: workouts.reduce(0) { $0 + ($1.activeEnergyKcal ?? 0) },
            durationSeconds: workouts.reduce(0) { $0 + $1.durationSeconds },
            distanceMeters: workouts.reduce(0) { $0 + ($1.distanceMeters ?? 0) }
        )
    }

    static func dailyActiveEnergy(
        for workouts: [HealthWorkout],
        lastDays: Int = 30,
        today: Date = Date(),
        calendar: Calendar = .current
    ) -> [(date: Date, kilocalories: Double)] {
        var energyByDay: [Date: Double] = [:]
        for workout in workouts {
            let day = calendar.startOfDay(for: workout.startedAt)
            energyByDay[day, default: 0] += workout.activeEnergyKcal ?? 0
        }

        let startDay = calendar.startOfDay(for: today)
        return (0..<lastDays).reversed().compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: startDay) else { return nil }
            return (date: date, kilocalories: energyByDay[date] ?? 0)
        }
    }
}
