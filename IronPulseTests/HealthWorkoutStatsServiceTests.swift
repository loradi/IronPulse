import Foundation
import Testing
@testable import IronPulse

struct HealthWorkoutStatsServiceTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }

    private func workout(startedAt: Date, energy: Double? = nil, duration: Double = 0, distance: Double? = nil) -> HealthWorkout {
        HealthWorkout(
            healthKitUUID: UUID().uuidString,
            startedAt: startedAt,
            endedAt: startedAt,
            durationSeconds: duration,
            activityKind: "running",
            sourceName: "Apple Watch",
            sourceBundleIdentifier: "com.apple.health",
            activeEnergyKcal: energy,
            distanceMeters: distance
        )
    }

    @Test func resumeAcumulaSoloValoresDisponibles() {
        let summary = HealthWorkoutStatsService.summary(for: [
            workout(startedAt: date(2026, 9, 1), energy: 350, duration: 1800, distance: 4000),
            workout(startedAt: date(2026, 9, 2), duration: 900)
        ])

        #expect(summary.workoutCount == 2)
        #expect(summary.activeEnergyKcal == 350)
        #expect(summary.durationSeconds == 2700)
        #expect(summary.distanceMeters == 4000)
    }

    @Test func energiaDiariaEntregaTodosLosDiasDelRango() {
        let points = HealthWorkoutStatsService.dailyActiveEnergy(
            for: [workout(startedAt: date(2026, 9, 2), energy: 250)],
            lastDays: 3,
            today: date(2026, 9, 3),
            calendar: calendar
        )

        #expect(points.count == 3)
        #expect(points[0].kilocalories == 0)
        #expect(points[1].kilocalories == 250)
        #expect(points[2].kilocalories == 0)
    }
}
