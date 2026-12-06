# Especificación Técnica: WorkoutGeneratorService (Swift/SwiftData)

Este documento detalla la implementación lógica del servicio nativo para la generación de rutinas de entrenamiento, operando de forma 100% local mediante un motor de reglas determinista.

## 1. Estructuras de Datos (Modelos SwiftData)

```swift
import Foundation
import SwiftData

@Model
final class UserProfile {
    var availableDays: Int // 1-6
    var goal: PrimaryGoal
    var experienceLevel: ExperienceLevel
    
    init(availableDays: Int, goal: PrimaryGoal, experienceLevel: ExperienceLevel) {
        self.availableDays = availableDays
        self.goal = goal
        self.experienceLevel = experienceLevel
    }
}

enum PrimaryGoal: String, Codable {
    case strength, hypertrophy, endurance
}

enum ExperienceLevel: String, Codable {
    case beginner, intermediate, advanced
}

@Model
final class Exercise {
    @Attribute(.unique) var name: String
    var muscleGroup: MuscleGroup
    var isCompound: Bool
    
    init(name: String, muscleGroup: MuscleGroup, isCompound: Bool) {
        self.name = name
        self.muscleGroup = muscleGroup
        self.isCompound = isCompound
    }
}

enum MuscleGroup: String, Codable {
    case chest, back, legs, shoulders, biceps, triceps, core
}

@Model
final class WorkoutRoutine {
    var id: UUID
    var createdAt: Date
    var splitType: WorkoutSplit
    @Relationship(deleteRule: .cascade) var sessions: [WorkoutSession]
    
    init(splitType: WorkoutSplit) {
        self.id = UUID()
        self.createdAt = Date()
        self.splitType = splitType
        self.sessions = []
    }
}

@Model
final class WorkoutSession {
    var name: String // e.g., "Push Day", "Full Body A"
    @Relationship var exercises: [ScheduledExercise]
    
    init(name: String) {
        self.name = name
        self.exercises = []
    }
}

@Model
final class ScheduledExercise {
    var exercise: Exercise
    var sets: Int
    var reps: Int
    var restSeconds: Int
    
    init(exercise: Exercise, sets: Int, reps: Int, restSeconds: Int) {
        self.exercise = exercise
        self.sets = sets
        self.reps = reps
        self.restSeconds = restSeconds
    }
}
```

## 2. Motor de Reglas (WorkoutGeneratorService)

```swift
import Foundation
import SwiftData

class WorkoutGeneratorService {
    private var modelContext: ModelContext
    
    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }
    
    func generateRoutine(for profile: UserProfile) throws -> WorkoutRoutine {
        // 1. Determinar el Split
        let split = determineSplit(days: profile.availableDays)
        let routine = WorkoutRoutine(splitType: split)
        
        // 2. Obtener ejercicios de SwiftData
        let allExercises = try modelContext.fetch(FetchDescriptor<Exercise>())
        
        // 3. Generar sesiones según el split
        switch split {
        case .fullBody:
            routine.sessions = [generateFullBodySession(allExercises, profile: profile)]
        case .upperLower:
            routine.sessions = [
                generateSession(name: "Tren Superior", groups: [.chest, .back, .shoulders, .biceps, .triceps], exercises: allExercises, profile: profile),
                generateSession(name: "Tren Inferior", groups: [.legs, .core], exercises: allExercises, profile: profile)
            ]
        case .pushPullLegs:
            routine.sessions = [
                generateSession(name: "Empuje (Push)", groups: [.chest, .shoulders, .triceps], exercises: allExercises, profile: profile),
                generateSession(name: "Tracción (Pull)", groups: [.back, .biceps], exercises: allExercises, profile: profile),
                generateSession(name: "Pierna (Legs)", groups: [.legs], exercises: allExercises, profile: profile)
            ]
        }
        
        // 4. Persistir
        modelContext.insert(routine)
        return routine
    }
    
    private func determineSplit(days: Int) -> WorkoutSplit {
        switch days {
        case 1...3: return .fullBody
        case 4: return .upperLower
        default: return .pushPullLegs
        }
    }
    
    private func generateSession(name: String, groups: [MuscleGroup], exercises: [Exercise], profile: UserProfile) -> WorkoutSession {
        let session = WorkoutSession(name: name)
        
        for group in groups {
            // Priorizar Compuestos
            let compounds = exercises.filter { $0.muscleGroup == group && $0.isCompound }
            if let primary = compounds.randomElement() {
                session.exercises.append(applyVolumeRules(to: primary, goal: profile.goal))
            }
            
            // Añadir Aislamiento
            let isolation = exercises.filter { $0.muscleGroup == group && !$0.isCompound }
            if let secondary = isolation.randomElement() {
                session.exercises.append(applyVolumeRules(to: secondary, goal: profile.goal))
            }
        }
        
        return session
    }
    
    private func applyVolumeRules(to exercise: Exercise, goal: PrimaryGoal) -> ScheduledExercise {
        switch goal {
        case .strength:
            return ScheduledExercise(exercise: exercise, sets: 5, reps: 5, restSeconds: 180)
        case .hypertrophy:
            return ScheduledExercise(exercise: exercise, sets: 3, reps: 10, restSeconds: 90)
        case .endurance:
            return ScheduledExercise(exercise: exercise, sets: 3, reps: 15, restSeconds: 60)
        }
    }
}

enum WorkoutSplit: String, Codable {
    case fullBody = "Full Body"
    case upperLower = "Upper / Lower"
    case pushPullLegs = "Push / Pull / Legs"
}
```
