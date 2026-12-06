import Foundation
import Testing
@testable import IronPulse

struct WorkoutProgressionServiceTests {
    private func makeSet(
        weight: Double = 40,
        reps: Int = 12,
        minimum: Int = 8,
        maximum: Int = 12,
        rir: Int? = 2
    ) -> SetLog {
        SetLog(
            exerciseId: "press",
            setIndex: 0,
            weightKg: weight,
            repsCompleted: reps,
            restSeconds: 90,
            targetRepsMin: minimum,
            targetRepsMax: maximum,
            repsInReserve: rir,
            isCompleted: true
        )
    }

    @Test func aumentaElPesoSoloTrasCompletarElRangoConMargen() {
        let suggestion = WorkoutProgressionService.nextWeight(
            from: 40,
            sets: [makeSet(), makeSet()]
        )
        #expect(suggestion == 42.5)
    }

    @Test func mantieneElPesoSinEsfuerzoRegistrado() {
        let suggestion = WorkoutProgressionService.nextWeight(
            from: 40,
            sets: [makeSet(rir: nil), makeSet(rir: nil)]
        )
        #expect(suggestion == 40)
    }

    @Test func reduceLaCargaTrasFallosConEsfuerzoMaximo() {
        let suggestion = WorkoutProgressionService.nextWeight(
            from: 40,
            sets: [makeSet(reps: 6, rir: 0)]
        )
        #expect(suggestion == 38)
    }
}
