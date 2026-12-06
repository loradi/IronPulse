import Foundation
import Testing
@testable import IronPulse

struct RecoveryStatusServiceTests {
    private func exercise(_ id: String, group: MuscleGroup, secondary: [MuscleGroup] = []) -> Exercise {
        Exercise(
            id: id,
            nameEs: id,
            nameEn: id,
            nameFr: id,
            muscleGroup: group,
            secondaryMuscles: secondary,
            equipment: .barbell,
            instructionsEs: [],
            instructionsEn: [],
            instructionsFr: [],
            gifFileName: ""
        )
    }

    @Test func incluyeLosGruposDelEjercicioReciente() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let log = WorkoutLog(
            startDate: now.addingTimeInterval(-3_600),
            endDate: now.addingTimeInterval(-3_000),
            routineName: "Test",
            dayTitle: "Upper",
            completedSets: [
                SetLog(
                    exerciseId: "press",
                    setIndex: 0,
                    weightKg: 40,
                    repsCompleted: 10,
                    restSeconds: 60,
                    targetRepsMin: 8,
                    targetRepsMax: 12,
                    isCompleted: true
                )
            ]
        )

        let groups = RecoveryStatusService.recentlyTrainedMuscleGroups(
            in: [log],
            catalog: [exercise("press", group: .chest, secondary: [.triceps])],
            now: now
        )

        #expect(groups == [.chest, .triceps])
    }

    @Test func ignoraSesionesFueraDeLaVentanaDeRecuperacion() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let log = WorkoutLog(
            startDate: now.addingTimeInterval(-60 * 60 * 60),
            endDate: now.addingTimeInterval(-60 * 60 * 60),
            routineName: "Test",
            dayTitle: "Upper",
            completedSets: []
        )

        let groups = RecoveryStatusService.recentlyTrainedMuscleGroups(
            in: [log],
            catalog: [exercise("press", group: .chest)],
            now: now
        )

        #expect(groups.isEmpty)
    }
}
