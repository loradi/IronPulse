import Foundation
import SwiftData

#if canImport(HealthKit)
import HealthKit

final class HealthKitProfileImporter {
    private let healthStore = HKHealthStore()
    private var workoutObserverQuery: HKObserverQuery?

    var isHealthDataAvailable: Bool {
        HKHealthStore.isHealthDataAvailable()
    }

    var readTypes: Set<HKObjectType> {
        var types = Set<HKObjectType>()

        if let bodyMass = HKObjectType.quantityType(forIdentifier: .bodyMass) {
            types.insert(bodyMass)
        }

        if let leanBodyMass = HKObjectType.quantityType(forIdentifier: .leanBodyMass) {
            types.insert(leanBodyMass)
        }

        if let height = HKObjectType.quantityType(forIdentifier: .height) {
            types.insert(height)
        }

        if let stepCount = HKObjectType.quantityType(forIdentifier: .stepCount) {
            types.insert(stepCount)
        }

        if let activeEnergy = HKObjectType.quantityType(forIdentifier: .activeEnergyBurned) {
            types.insert(activeEnergy)
        }

        if let restingHeartRate = HKObjectType.quantityType(forIdentifier: .restingHeartRate) {
            types.insert(restingHeartRate)
        }

        if let heartRate = HKObjectType.quantityType(forIdentifier: .heartRate) {
            types.insert(heartRate)
        }

        for identifier in [
            HKQuantityTypeIdentifier.distanceWalkingRunning,
            .distanceCycling,
            .distanceSwimming
        ] {
            if let distance = HKObjectType.quantityType(forIdentifier: identifier) {
                types.insert(distance)
            }
        }

        if let biologicalSex = HKObjectType.characteristicType(forIdentifier: .biologicalSex) {
            types.insert(biologicalSex)
        }

        if let dateOfBirth = HKObjectType.characteristicType(forIdentifier: .dateOfBirth) {
            types.insert(dateOfBirth)
        }

        types.insert(HKObjectType.workoutType())
        return types
    }

    func requestAuthorization() async throws {
        guard isHealthDataAvailable else {
            throw HealthKitProfileImporterError.healthDataUnavailable
        }

        try await healthStore.requestAuthorization(toShare: [], read: readTypes)
    }

    func makeSnapshot(for profile: UserProfile? = nil) async throws -> HealthSnapshot {
        guard isHealthDataAvailable else {
            throw HealthKitProfileImporterError.healthDataUnavailable
        }

        async let bodyMass = latestQuantity(.bodyMass, unit: .gramUnit(with: .kilo))
        async let leanBodyMass = latestQuantity(.leanBodyMass, unit: .gramUnit(with: .kilo))
        async let height = latestQuantity(.height, unit: .meterUnit(with: .centi))
        async let steps = cumulativeQuantity(.stepCount, unit: .count(), daysBack: 7)
        async let activeEnergy = cumulativeQuantity(.activeEnergyBurned, unit: .kilocalorie(), daysBack: 7)
        async let restingHeartRate = latestQuantity(.restingHeartRate, unit: HKUnit.count().unitDivided(by: .minute()))
        async let workoutMinutes = workoutMinutes(daysBack: 7)

        let snapshot = HealthSnapshot(
            bodyMassKg: await bodyMass,
            leanBodyMassKg: await leanBodyMass,
            heightCm: await height,
            biologicalSex: readBiologicalSex(),
            dateOfBirth: readDateOfBirth(),
            stepCount: await steps,
            activeEnergyKcal: await activeEnergy,
            restingHeartRateBPM: await restingHeartRate,
            workoutMinutes: await workoutMinutes,
            profile: profile
        )

        apply(snapshot, to: profile)
        return snapshot
    }

    @MainActor
    func syncWorkouts(for profile: UserProfile, in context: ModelContext) async throws -> HealthWorkoutSyncResult {
        guard isHealthDataAvailable else {
            throw HealthKitProfileImporterError.healthDataUnavailable
        }

        let existingByID = Dictionary(uniqueKeysWithValues: profile.healthWorkouts.map { ($0.healthKitUUID, $0) })
        let workouts = await fetchWorkouts()
        var importedCount = 0
        var updatedCount = 0

        for workout in workouts {
            let values = values(for: workout)

            if let existing = existingByID[workout.uuid.uuidString] {
                update(existing, with: values)
                updatedCount += 1
            } else {
                let healthWorkout = HealthWorkout(
                    healthKitUUID: workout.uuid.uuidString,
                    startedAt: values.startedAt,
                    endedAt: values.endedAt,
                    durationSeconds: values.durationSeconds,
                    activityKind: values.activityKind,
                    sourceName: values.sourceName,
                    sourceBundleIdentifier: values.sourceBundleIdentifier,
                    activeEnergyKcal: values.activeEnergyKcal,
                    distanceMeters: values.distanceMeters,
                    averageHeartRateBPM: values.averageHeartRateBPM,
                    maximumHeartRateBPM: values.maximumHeartRateBPM,
                    profile: profile
                )
                context.insert(healthWorkout)
                importedCount += 1
            }
        }

        return HealthWorkoutSyncResult(importedCount: importedCount, updatedCount: updatedCount)
    }

    /// HealthKit entrega avisos cuando una app compatible guarda un entrenamiento.
    /// Volvemos a consultar el historial y usamos el UUID del entrenamiento para
    /// actualizar sin duplicar, incluso cuando varios origenes lo modifican.
    func observeWorkouts(onChange: @escaping () -> Void) {
        guard isHealthDataAvailable else { return }

        if workoutObserverQuery == nil {
            let query = HKObserverQuery(sampleType: HKObjectType.workoutType(), predicate: nil) { _, completionHandler, error in
                defer { completionHandler() }
                guard error == nil else { return }
                DispatchQueue.main.async(execute: onChange)
            }

            workoutObserverQuery = query
            healthStore.execute(query)
        }

        healthStore.enableBackgroundDelivery(for: HKObjectType.workoutType(), frequency: .immediate) { _, _ in }
    }

    private func apply(_ snapshot: HealthSnapshot, to profile: UserProfile?) {
        guard let profile else { return }

        // La importacion es una accion solicitada por la persona: los valores
        // disponibles en Salud reemplazan el perfil. Las correcciones manuales
        // posteriores se guardan normalmente hasta la siguiente importacion.
        if let bodyMassKg = snapshot.bodyMassKg {
            profile.weightKg = bodyMassKg
        }

        if let heightCm = snapshot.heightCm {
            profile.heightCm = heightCm
        }

        if snapshot.biologicalSex != .notSet {
            profile.biologicalSex = snapshot.biologicalSex
        }

        if let dateOfBirth = snapshot.dateOfBirth,
           let years = Calendar.current.dateComponents([.year], from: dateOfBirth, to: Date()).year,
           years > 0 {
            profile.age = years
        }
    }

    private func readBiologicalSex() -> BiologicalSex {
        do {
            switch try healthStore.biologicalSex().biologicalSex {
            case .female:
                return .female
            case .male:
                return .male
            case .other:
                return .other
            case .notSet:
                return .notSet
            @unknown default:
                return .notSet
            }
        } catch {
            return .notSet
        }
    }

    private func readDateOfBirth() -> Date? {
        do {
            let components = try healthStore.dateOfBirthComponents()
            return Calendar.current.date(from: components)
        } catch {
            return nil
        }
    }

    private func latestQuantity(_ identifier: HKQuantityTypeIdentifier, unit: HKUnit) async -> Double? {
        guard let quantityType = HKObjectType.quantityType(forIdentifier: identifier) else {
            return nil
        }

        let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)

        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: quantityType, predicate: nil, limit: 1, sortDescriptors: [sort]) { _, samples, error in
                // Cualquier error de esta consulta (incluido "sin dato") se
                // trata como que este dato en particular no esta disponible,
                // no como un fallo que deba abortar el resto de la
                // importacion - ver el mismo razonamiento en cumulativeQuantity.
                guard error == nil else {
                    continuation.resume(returning: nil)
                    return
                }

                let value = (samples?.first as? HKQuantitySample)?.quantity.doubleValue(for: unit)
                continuation.resume(returning: value)
            }

            healthStore.execute(query)
        }
    }

    private func cumulativeQuantity(_ identifier: HKQuantityTypeIdentifier, unit: HKUnit, daysBack: Int) async -> Double? {
        guard let quantityType = HKObjectType.quantityType(forIdentifier: identifier) else {
            return nil
        }

        let startDate = Calendar.current.date(byAdding: .day, value: -daysBack, to: Date()) ?? Date()
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: Date(), options: .strictStartDate)

        return await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(quantityType: quantityType, quantitySamplePredicate: predicate, options: .cumulativeSum) { _, statistics, error in
                // HKStatisticsQuery, a diferencia de HKSampleQuery, reporta un
                // error (no un resultado vacio) cuando no hay NINGUNA muestra
                // en el rango pedido - algo totalmente normal (ej. sin datos
                // de pasos esta semana) y no un fallo real. Se trata como
                // "sin dato" en vez de abortar toda la importacion.
                guard error == nil else {
                    continuation.resume(returning: nil)
                    return
                }

                let value = statistics?.sumQuantity()?.doubleValue(for: unit)
                continuation.resume(returning: value)
            }

            healthStore.execute(query)
        }
    }

    private func workoutMinutes(daysBack: Int) async -> Double? {
        let startDate = Calendar.current.date(byAdding: .day, value: -daysBack, to: Date()) ?? Date()
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: Date(), options: .strictStartDate)
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)

        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: HKObjectType.workoutType(), predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: [sort]) { _, samples, error in
                guard error == nil else {
                    continuation.resume(returning: nil)
                    return
                }

                let workouts = samples as? [HKWorkout] ?? []
                let minutes = workouts.reduce(0.0) { $0 + ($1.duration / 60.0) }
                continuation.resume(returning: minutes)
            }

            healthStore.execute(query)
        }
    }

    private func fetchWorkouts() async -> [HKWorkout] {
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)

        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: HKObjectType.workoutType(),
                predicate: nil,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: [sort]
            ) { _, samples, error in
                guard error == nil else {
                    continuation.resume(returning: [])
                    return
                }
                continuation.resume(returning: samples as? [HKWorkout] ?? [])
            }
            healthStore.execute(query)
        }
    }

    private func values(for workout: HKWorkout) -> HealthWorkoutValues {
        let energy = quantityValue(in: workout, identifier: .activeEnergyBurned, unit: .kilocalorie(), statistic: .sum)
        let distance = [
            HKQuantityTypeIdentifier.distanceWalkingRunning,
            .distanceCycling,
            .distanceSwimming
        ]
        .compactMap { quantityValue(in: workout, identifier: $0, unit: .meter(), statistic: .sum) }
        .first
        let heartRateUnit = HKUnit.count().unitDivided(by: .minute())
        let averageHeartRate = quantityValue(in: workout, identifier: .heartRate, unit: heartRateUnit, statistic: .average)
        let maximumHeartRate = quantityValue(in: workout, identifier: .heartRate, unit: heartRateUnit, statistic: .maximum)

        return HealthWorkoutValues(
            startedAt: workout.startDate,
            endedAt: workout.endDate,
            durationSeconds: workout.duration,
            activityKind: activityKind(for: workout.workoutActivityType),
            sourceName: workout.sourceRevision.source.name,
            sourceBundleIdentifier: workout.sourceRevision.source.bundleIdentifier,
            activeEnergyKcal: energy,
            distanceMeters: distance,
            averageHeartRateBPM: averageHeartRate,
            maximumHeartRateBPM: maximumHeartRate
        )
    }

    private func update(_ healthWorkout: HealthWorkout, with values: HealthWorkoutValues) {
        healthWorkout.startedAt = values.startedAt
        healthWorkout.endedAt = values.endedAt
        healthWorkout.durationSeconds = values.durationSeconds
        healthWorkout.activityKind = values.activityKind
        healthWorkout.sourceName = values.sourceName
        healthWorkout.sourceBundleIdentifier = values.sourceBundleIdentifier
        healthWorkout.activeEnergyKcal = values.activeEnergyKcal
        healthWorkout.distanceMeters = values.distanceMeters
        healthWorkout.averageHeartRateBPM = values.averageHeartRateBPM
        healthWorkout.maximumHeartRateBPM = values.maximumHeartRateBPM
    }

    private func quantityValue(
        in workout: HKWorkout,
        identifier: HKQuantityTypeIdentifier,
        unit: HKUnit,
        statistic: WorkoutStatistic
    ) -> Double? {
        guard let type = HKObjectType.quantityType(forIdentifier: identifier),
              let statistics = workout.statistics(for: type) else {
            return nil
        }
        let quantity: HKQuantity?
        switch statistic {
        case .sum:
            quantity = statistics.sumQuantity()
        case .average:
            quantity = statistics.averageQuantity()
        case .maximum:
            quantity = statistics.maximumQuantity()
        }
        guard let quantity else { return nil }
        return quantity.doubleValue(for: unit)
    }

    private func activityKind(for activityType: HKWorkoutActivityType) -> String {
        switch activityType {
        case .running:
            return "running"
        case .walking:
            return "walking"
        case .cycling:
            return "cycling"
        case .swimming:
            return "swimming"
        case .traditionalStrengthTraining, .functionalStrengthTraining:
            return "strength"
        case .yoga:
            return "yoga"
        default:
            return "workout"
        }
    }
}

private enum WorkoutStatistic {
    case sum
    case average
    case maximum
}

private struct HealthWorkoutValues {
    let startedAt: Date
    let endedAt: Date
    let durationSeconds: Double
    let activityKind: String
    let sourceName: String
    let sourceBundleIdentifier: String
    let activeEnergyKcal: Double?
    let distanceMeters: Double?
    let averageHeartRateBPM: Double?
    let maximumHeartRateBPM: Double?
}

struct HealthWorkoutSyncResult {
    let importedCount: Int
    let updatedCount: Int
}

enum HealthKitProfileImporterError: LocalizedError {
    case healthDataUnavailable

    var errorDescription: String? {
        switch self {
        case .healthDataUnavailable:
            return String(
                localized: "health.error.unavailable_device",
                defaultValue: "HealthKit no está disponible en este dispositivo.",
                bundle: AppLanguage.current.bundle,
                locale: AppLanguage.current.locale
            )
        }
    }
}
#else
final class HealthKitProfileImporter {
    var isHealthDataAvailable: Bool { false }

    func requestAuthorization() async throws {
        throw HealthKitProfileImporterError.healthDataUnavailable
    }

    func makeSnapshot(for profile: UserProfile? = nil) async throws -> HealthSnapshot {
        throw HealthKitProfileImporterError.healthDataUnavailable
    }

    func syncWorkouts(for profile: UserProfile, in context: ModelContext) async throws -> HealthWorkoutSyncResult {
        throw HealthKitProfileImporterError.healthDataUnavailable
    }

    func observeWorkouts(onChange: @escaping () -> Void) {}
}

struct HealthWorkoutSyncResult {
    let importedCount: Int
    let updatedCount: Int
}

enum HealthKitProfileImporterError: LocalizedError {
    case healthDataUnavailable

    var errorDescription: String? {
        String(
            localized: "health.error.unavailable_platform",
            defaultValue: "HealthKit no está disponible en esta plataforma.",
            bundle: AppLanguage.current.bundle,
            locale: AppLanguage.current.locale
        )
    }
}
#endif
