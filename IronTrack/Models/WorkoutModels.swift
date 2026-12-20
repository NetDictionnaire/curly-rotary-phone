import Foundation
import SwiftData

@Model
final class WorkoutTemplate {
    var id: UUID
    var name: String
    var notes: String
    var colorHex: String
    var createdAt: Date
    var lastUsedAt: Date?

    @Relationship(deleteRule: .cascade, inverse: \TemplateExercise.template)
    var exercises: [TemplateExercise]

    var sortedExercises: [TemplateExercise] {
        exercises.sorted { $0.order < $1.order }
    }

    init(
        id: UUID = UUID(),
        name: String,
        notes: String = "",
        colorHex: String = "#30D158",
        createdAt: Date = .now,
        lastUsedAt: Date? = nil,
        exercises: [TemplateExercise] = []
    ) {
        self.id = id
        self.name = name
        self.notes = notes
        self.colorHex = colorHex
        self.createdAt = createdAt
        self.lastUsedAt = lastUsedAt
        self.exercises = exercises
    }
}

@Model
final class TemplateExercise {
    var id: UUID
    var exerciseId: String
    var exerciseName: String
    var order: Int
    var defaultSets: Int
    var defaultRestSeconds: Int
    var targetReps: String
    var notes: String
    var template: WorkoutTemplate?

    init(
        id: UUID = UUID(),
        exerciseId: String,
        exerciseName: String,
        order: Int,
        defaultSets: Int = 3,
        defaultRestSeconds: Int = 90,
        targetReps: String = "8-12",
        notes: String = "",
        template: WorkoutTemplate? = nil
    ) {
        self.id = id
        self.exerciseId = exerciseId
        self.exerciseName = exerciseName
        self.order = order
        self.defaultSets = defaultSets
        self.defaultRestSeconds = defaultRestSeconds
        self.targetReps = targetReps
        self.notes = notes
        self.template = template
    }
}

@Model
final class WorkoutSession {
    var id: UUID
    var name: String
    var templateId: UUID?
    var startedAt: Date
    var endedAt: Date?
    var isCompleted: Bool
    var notes: String

    @Relationship(deleteRule: .cascade, inverse: \SessionExercise.session)
    var exercises: [SessionExercise]

    var sortedExercises: [SessionExercise] {
        exercises.sorted { $0.order < $1.order }
    }

    var totalVolume: Double {
        exercises
            .flatMap(\.sets)
            .filter { $0.isCompleted && $0.setType != .warmup }
            .reduce(0) { $0 + $1.volume }
    }

    var totalSetsCompleted: Int {
        exercises
            .flatMap(\.sets)
            .filter(\.isCompleted)
            .count
    }

    var durationSeconds: TimeInterval {
        max(0, (endedAt ?? .now).timeIntervalSince(startedAt))
    }

    init(
        id: UUID = UUID(),
        name: String,
        templateId: UUID? = nil,
        startedAt: Date = .now,
        endedAt: Date? = nil,
        isCompleted: Bool = false,
        notes: String = "",
        exercises: [SessionExercise] = []
    ) {
        self.id = id
        self.name = name
        self.templateId = templateId
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.isCompleted = isCompleted
        self.notes = notes
        self.exercises = exercises
    }
}

@Model
final class SessionExercise {
    var id: UUID
    var exerciseId: String
    var exerciseName: String
    var primaryMuscleRaw: String
    var equipmentRaw: String
    var order: Int
    var restSeconds: Int
    var notes: String
    var session: WorkoutSession?

    @Relationship(deleteRule: .cascade, inverse: \WorkoutSet.sessionExercise)
    var sets: [WorkoutSet]

    var sortedSets: [WorkoutSet] {
        sets.sorted { $0.order < $1.order }
    }

    var primaryMuscle: MuscleGroup {
        get { MuscleGroup(rawValue: primaryMuscleRaw) ?? .chest }
        set { primaryMuscleRaw = newValue.rawValue }
    }

    var equipment: Equipment {
        get { Equipment(rawValue: equipmentRaw) ?? .barbell }
        set { equipmentRaw = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        exerciseId: String,
        exerciseName: String,
        primaryMuscle: MuscleGroup = .chest,
        equipment: Equipment = .barbell,
        order: Int,
        restSeconds: Int = 90,
        notes: String = "",
        session: WorkoutSession? = nil,
        sets: [WorkoutSet] = []
    ) {
        self.id = id
        self.exerciseId = exerciseId
        self.exerciseName = exerciseName
        self.primaryMuscleRaw = primaryMuscle.rawValue
        self.equipmentRaw = equipment.rawValue
        self.order = order
        self.restSeconds = restSeconds
        self.notes = notes
        self.session = session
        self.sets = sets
    }
}

@Model
final class WorkoutSet {
    var id: UUID
    var order: Int
    var weight: Double
    var reps: Int
    var rpe: Double?
    var rir: Int?
    var setTypeRaw: String
    var isCompleted: Bool
    var isPR: Bool
    var completedAt: Date?
    var sessionExercise: SessionExercise?

    var setType: SetType {
        get { SetType(rawValue: setTypeRaw) ?? .working }
        set { setTypeRaw = newValue.rawValue }
    }

    var volume: Double {
        weight * Double(reps)
    }

    init(
        id: UUID = UUID(),
        order: Int,
        weight: Double = 0,
        reps: Int = 0,
        rpe: Double? = nil,
        rir: Int? = nil,
        setType: SetType = .working,
        isCompleted: Bool = false,
        isPR: Bool = false,
        completedAt: Date? = nil,
        sessionExercise: SessionExercise? = nil
    ) {
        self.id = id
        self.order = order
        self.weight = weight
        self.reps = reps
        self.rpe = rpe
        self.rir = rir
        self.setTypeRaw = setType.rawValue
        self.isCompleted = isCompleted
        self.isPR = isPR
        self.completedAt = completedAt
        self.sessionExercise = sessionExercise
    }
}
