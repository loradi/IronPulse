import Foundation
import SwiftData

@Model
final class UserProfile {
    @Attribute(.unique) var id: UUID
    var name: String
    var age: Int
    var weightKg: Double
    var heightCm: Double
    var experienceLevel: ExperienceLevel
    var primaryGoal: PrimaryGoal
    var workoutDaysPerWeek: Int
    var workoutDurationMinutes: Int = 45
    var preferredEquipment: [EquipmentType]
    var favoriteExerciseIDs: [String] = []
    var excludedExerciseIDs: [String] = []
    var trainingNotes: String = ""
    var biologicalSex: BiologicalSex = BiologicalSex.notSet
    var createdAt: Date
    var photoData: Data?

    @Relationship(deleteRule: .cascade, inverse: \HealthSnapshot.profile)
    var healthSnapshots: [HealthSnapshot]

    @Relationship(deleteRule: .cascade, inverse: \WorkoutRoutine.profile)
    var routines: [WorkoutRoutine]

    @Relationship(deleteRule: .cascade, inverse: \WorkoutLog.profile)
    var workoutLogs: [WorkoutLog]

    @Relationship(deleteRule: .cascade, inverse: \HealthWorkout.profile)
    var healthWorkouts: [HealthWorkout]

    var activeRoutine: WorkoutRoutine? {
        routines.first { $0.isActive }
    }

    init(
        id: UUID = UUID(),
        name: String,
        age: Int,
        weightKg: Double,
        heightCm: Double,
        experienceLevel: ExperienceLevel = .beginner,
        primaryGoal: PrimaryGoal = .hypertrophy,
        workoutDaysPerWeek: Int = 3,
        workoutDurationMinutes: Int = 45,
        preferredEquipment: [EquipmentType] = [.fullGym],
        favoriteExerciseIDs: [String] = [],
        excludedExerciseIDs: [String] = [],
        trainingNotes: String = "",
        biologicalSex: BiologicalSex = .notSet,
        createdAt: Date = Date(),
        photoData: Data? = nil,
        healthSnapshots: [HealthSnapshot] = [],
        routines: [WorkoutRoutine] = [],
        workoutLogs: [WorkoutLog] = [],
        healthWorkouts: [HealthWorkout] = []
    ) {
        self.id = id
        self.name = name
        self.age = age
        self.weightKg = weightKg
        self.heightCm = heightCm
        self.experienceLevel = experienceLevel
        self.primaryGoal = primaryGoal
        self.workoutDaysPerWeek = workoutDaysPerWeek
        self.workoutDurationMinutes = workoutDurationMinutes
        self.preferredEquipment = preferredEquipment
        self.favoriteExerciseIDs = favoriteExerciseIDs
        self.excludedExerciseIDs = excludedExerciseIDs
        self.trainingNotes = trainingNotes
        self.biologicalSex = biologicalSex
        self.createdAt = createdAt
        self.photoData = photoData
        self.healthSnapshots = healthSnapshots
        self.routines = routines
        self.workoutLogs = workoutLogs
        self.healthWorkouts = healthWorkouts
    }
}

extension UserProfile {
    /// Unico punto de activacion de rutinas: lo usan tanto el generador como el armador manual.
    /// Las rutinas viejas quedan con isActive = false a modo de historial, no se borran.
    func activate(_ routine: WorkoutRoutine, in context: ModelContext) {
        for existing in routines {
            existing.isActive = false
        }
        routine.isActive = true
        routine.profile = self
        context.insert(routine)
        try? context.save()
    }
}
