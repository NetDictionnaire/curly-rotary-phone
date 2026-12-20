import Foundation
import SwiftData

/// Initialise le catalogue d'exercices, les programmes par défaut et (sur demande) des données de démo.
enum DataSeeder {
    /// Insère de manière idempotente les exercices manquants, met à jour les exercices intégrés existants et crée les 4 programmes initiaux.
    static func seedIfNeeded(context: ModelContext) {
        let existingExercises = (try? context.fetch(FetchDescriptor<Exercise>())) ?? []
        let existingByID = Dictionary(existingExercises.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })

        var hasChanges = false
        for seed in ExerciseCatalog.all {
            if let existing = existingByID[seed.id] {
                guard !existing.isCustom else { continue }
                let secondaryRaw = seed.secondaryMuscles.map(\.rawValue)
                if existing.name != seed.name
                    || existing.primaryMuscleRaw != seed.primaryMuscle.rawValue
                    || existing.secondaryMusclesRaw != secondaryRaw
                    || existing.equipmentRaw != seed.equipment.rawValue
                    || existing.notes != seed.notes
                    || existing.isTrending != seed.isTrending
                {
                    existing.name = seed.name
                    existing.primaryMuscleRaw = seed.primaryMuscle.rawValue
                    existing.secondaryMusclesRaw = secondaryRaw
                    existing.equipmentRaw = seed.equipment.rawValue
                    existing.notes = seed.notes
                    existing.isTrending = seed.isTrending
                    hasChanges = true
                }
            } else {
                let exercise = Exercise(
                    id: seed.id,
                    name: seed.name,
                    primaryMuscle: seed.primaryMuscle,
                    secondaryMuscles: seed.secondaryMuscles,
                    equipment: seed.equipment,
                    notes: seed.notes,
                    isCustom: false,
                    isTrending: seed.isTrending
                )
                context.insert(exercise)
                hasChanges = true
            }
        }

        let templateCount = (try? context.fetchCount(FetchDescriptor<WorkoutTemplate>())) ?? 0
        if templateCount == 0 {
            seedDefaultTemplates(context: context)
            hasChanges = true
        }

        if hasChanges {
            try? context.save()
        }
    }

    /// Insère 6 séances de démonstration uniquement si aucune séance n'existe encore.
    static func seedSampleHistoryIfNeeded(context: ModelContext) {
        let sessionCount = (try? context.fetchCount(FetchDescriptor<WorkoutSession>())) ?? 0
        guard sessionCount == 0 else { return }
        seedDemoHistory(context: context)
    }

    /// Insère 6 séances réalistes réparties sur les 3 dernières semaines pour prévisualiser les graphiques.
    static func seedDemoHistory(context: ModelContext) {
        let calendar = Calendar.current
        let now = Date()

        func date(daysAgo: Int, hour: Int = 18, minute: Int = 0) -> Date {
            let shifted = calendar.date(byAdding: .day, value: -daysAgo, to: now) ?? now
            return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: shifted) ?? shifted
        }

        let demoSessions: [DemoSessionSpec] = [
            // Semaine -3
            DemoSessionSpec(
                name: "Push — Hypertrophie",
                startedAt: date(daysAgo: 19, hour: 18),
                durationMinutes: 64,
                notes: "Bonne reprise, contrôle propre sur l'Incline Smith.",
                exercises: [
                    DemoExerciseSpec(
                        id: "incline-smith-machine-press",
                        restSeconds: 150,
                        sets: [
                            (.warmup, 40, 12, 5.0, 5, false),
                            (.working, 70, 10, 8.0, 2, false),
                            (.working, 70, 9, 8.5, 1, false),
                            (.working, 67.5, 9, 8.5, 1, false)
                        ]
                    ),
                    DemoExerciseSpec(
                        id: "larsen-press",
                        restSeconds: 150,
                        sets: [
                            (.working, 65, 9, 8.0, 2, false),
                            (.working, 65, 8, 8.5, 1, false),
                            (.working, 62.5, 9, 8.5, 1, false)
                        ]
                    ),
                    DemoExerciseSpec(
                        id: "pec-deck-seated-cable-fly",
                        restSeconds: 90,
                        sets: [
                            (.working, 55, 12, 8.0, 2, false),
                            (.working, 55, 12, 8.5, 1, false),
                            (.failure, 55, 11, 10.0, 0, false)
                        ]
                    ),
                    DemoExerciseSpec(
                        id: "egyptian-lateral-raise",
                        restSeconds: 75,
                        sets: [
                            (.working, 10, 14, 8.5, 1, false),
                            (.working, 10, 13, 9.0, 1, false),
                            (.working, 10, 12, 9.5, 0, false)
                        ]
                    ),
                    DemoExerciseSpec(
                        id: "jm-press-barre",
                        restSeconds: 120,
                        sets: [
                            (.working, 45, 10, 8.0, 2, false),
                            (.working, 45, 10, 8.5, 1, false),
                            (.working, 45, 9, 9.0, 1, false)
                        ]
                    )
                ]
            ),
            DemoSessionSpec(
                name: "Pull — Dos & Bras",
                startedAt: date(daysAgo: 17, hour: 18, minute: 15),
                durationMinutes: 68,
                notes: "Sensations top sur le tirage iliaque unilatéral.",
                exercises: [
                    DemoExerciseSpec(
                        id: "iliac-lat-pulldown",
                        restSeconds: 120,
                        sets: [
                            (.warmup, 20, 12, 5.5, 4, false),
                            (.working, 32.5, 11, 8.0, 2, false),
                            (.working, 32.5, 10, 8.5, 1, false),
                            (.working, 32.5, 10, 9.0, 1, false)
                        ]
                    ),
                    DemoExerciseSpec(
                        id: "chest-supported-t-bar-row",
                        restSeconds: 150,
                        sets: [
                            (.working, 50, 10, 8.0, 2, false),
                            (.working, 50, 9, 8.5, 1, false),
                            (.working, 50, 9, 9.0, 1, false)
                        ]
                    ),
                    DemoExerciseSpec(
                        id: "sagittal-plane-row",
                        restSeconds: 120,
                        sets: [
                            (.working, 45, 12, 8.0, 2, false),
                            (.working, 45, 11, 8.5, 1, false),
                            (.working, 45, 11, 9.0, 1, false)
                        ]
                    ),
                    DemoExerciseSpec(
                        id: "reverse-pec-deck",
                        restSeconds: 90,
                        sets: [
                            (.working, 40, 15, 8.5, 1, false),
                            (.working, 40, 14, 9.0, 1, false),
                            (.dropSet, 30, 14, 9.5, 0, false)
                        ]
                    ),
                    DemoExerciseSpec(
                        id: "bayesian-cable-curl",
                        restSeconds: 90,
                        sets: [
                            (.working, 12.5, 12, 8.5, 1, false),
                            (.working, 12.5, 11, 9.0, 1, false),
                            (.working, 12.5, 10, 9.5, 0, false)
                        ]
                    )
                ]
            ),
            // Semaine -2
            DemoSessionSpec(
                name: "Legs — Quad & Ischios",
                startedAt: date(daysAgo: 12, hour: 17, minute: 30),
                durationMinutes: 72,
                notes: "Pendulum Squat bien profond, pause en bas sur les mollets.",
                exercises: [
                    DemoExerciseSpec(
                        id: "pendulum-squat",
                        restSeconds: 180,
                        sets: [
                            (.warmup, 20, 10, 5.0, 5, false),
                            (.working, 40, 10, 8.0, 2, false),
                            (.working, 40, 9, 8.5, 1, false),
                            (.working, 40, 8, 9.0, 1, false)
                        ]
                    ),
                    DemoExerciseSpec(
                        id: "deficit-romanian-deadlift",
                        restSeconds: 180,
                        sets: [
                            (.working, 85, 8, 8.0, 2, false),
                            (.working, 85, 8, 8.5, 1, false),
                            (.working, 85, 7, 9.0, 1, false)
                        ]
                    ),
                    DemoExerciseSpec(
                        id: "seated-leg-curl",
                        restSeconds: 90,
                        sets: [
                            (.working, 55, 12, 8.0, 2, false),
                            (.working, 55, 11, 8.5, 1, false),
                            (.failure, 55, 10, 10.0, 0, false)
                        ]
                    ),
                    DemoExerciseSpec(
                        id: "leg-extension",
                        restSeconds: 90,
                        sets: [
                            (.working, 60, 13, 8.5, 1, false),
                            (.working, 60, 12, 9.0, 1, false),
                            (.dropSet, 45, 12, 10.0, 0, false)
                        ]
                    ),
                    DemoExerciseSpec(
                        id: "mollets-debout-machine",
                        restSeconds: 75,
                        sets: [
                            (.working, 70, 14, 8.5, 1, false),
                            (.working, 70, 13, 9.0, 1, false),
                            (.working, 70, 12, 9.5, 0, false)
                        ]
                    ),
                    DemoExerciseSpec(
                        id: "crunch-poulie-haute",
                        restSeconds: 75,
                        sets: [
                            (.working, 35, 15, 8.0, 2, false),
                            (.working, 35, 14, 8.5, 1, false),
                            (.working, 35, 13, 9.0, 1, false)
                        ]
                    )
                ]
            ),
            DemoSessionSpec(
                name: "Push — Hypertrophie",
                startedAt: date(daysAgo: 8, hour: 18, minute: 30),
                durationMinutes: 66,
                notes: "Progression propre sur tous les mouvements !",
                exercises: [
                    DemoExerciseSpec(
                        id: "incline-smith-machine-press",
                        restSeconds: 150,
                        sets: [
                            (.warmup, 42.5, 12, 5.0, 5, false),
                            (.working, 72.5, 10, 8.5, 1, true),
                            (.working, 72.5, 9, 9.0, 1, false),
                            (.working, 70, 9, 8.5, 1, false)
                        ]
                    ),
                    DemoExerciseSpec(
                        id: "larsen-press",
                        restSeconds: 150,
                        sets: [
                            (.working, 67.5, 9, 8.5, 1, true),
                            (.working, 67.5, 8, 9.0, 1, false),
                            (.working, 65, 9, 8.5, 1, false)
                        ]
                    ),
                    DemoExerciseSpec(
                        id: "pec-deck-seated-cable-fly",
                        restSeconds: 90,
                        sets: [
                            (.working, 57.5, 12, 8.5, 1, true),
                            (.working, 57.5, 11, 9.0, 1, false),
                            (.failure, 57.5, 10, 10.0, 0, false)
                        ]
                    ),
                    DemoExerciseSpec(
                        id: "egyptian-lateral-raise",
                        restSeconds: 75,
                        sets: [
                            (.working, 11, 13, 8.5, 1, true),
                            (.working, 11, 12, 9.0, 1, false),
                            (.working, 10, 14, 9.0, 1, false)
                        ]
                    ),
                    DemoExerciseSpec(
                        id: "jm-press-barre",
                        restSeconds: 120,
                        sets: [
                            (.working, 47.5, 10, 8.5, 1, true),
                            (.working, 47.5, 9, 9.0, 1, false),
                            (.working, 47.5, 9, 9.5, 0, false)
                        ]
                    )
                ]
            ),
            // Semaine en cours
            DemoSessionSpec(
                name: "Pull — Dos & Bras",
                startedAt: date(daysAgo: 4, hour: 18),
                durationMinutes: 70,
                notes: "Nouveau PR sur le T-Bar Row et le Bayesian Curl.",
                exercises: [
                    DemoExerciseSpec(
                        id: "iliac-lat-pulldown",
                        restSeconds: 120,
                        sets: [
                            (.warmup, 20, 12, 5.0, 5, false),
                            (.working, 35, 10, 8.5, 1, true),
                            (.working, 35, 10, 9.0, 1, false),
                            (.working, 32.5, 11, 9.0, 1, false)
                        ]
                    ),
                    DemoExerciseSpec(
                        id: "chest-supported-t-bar-row",
                        restSeconds: 150,
                        sets: [
                            (.working, 55, 10, 8.5, 1, true),
                            (.working, 55, 9, 9.0, 1, false),
                            (.working, 52.5, 10, 9.0, 1, false)
                        ]
                    ),
                    DemoExerciseSpec(
                        id: "sagittal-plane-row",
                        restSeconds: 120,
                        sets: [
                            (.working, 47.5, 12, 8.5, 1, true),
                            (.working, 47.5, 11, 9.0, 1, false),
                            (.working, 47.5, 10, 9.0, 1, false)
                        ]
                    ),
                    DemoExerciseSpec(
                        id: "reverse-pec-deck",
                        restSeconds: 90,
                        sets: [
                            (.working, 42.5, 15, 8.5, 1, true),
                            (.working, 42.5, 14, 9.0, 1, false),
                            (.dropSet, 32.5, 13, 10.0, 0, false)
                        ]
                    ),
                    DemoExerciseSpec(
                        id: "bayesian-cable-curl",
                        restSeconds: 90,
                        sets: [
                            (.working, 13.75, 12, 8.5, 1, true),
                            (.working, 13.75, 11, 9.0, 1, false),
                            (.failure, 13.75, 10, 10.0, 0, false)
                        ]
                    )
                ]
            ),
            DemoSessionSpec(
                name: "Legs — Quad & Ischios",
                startedAt: date(daysAgo: 1, hour: 17, minute: 45),
                durationMinutes: 74,
                notes: "Grosse séance jambes, +5 kg sur le RDL en déficit.",
                exercises: [
                    DemoExerciseSpec(
                        id: "pendulum-squat",
                        restSeconds: 180,
                        sets: [
                            (.warmup, 20, 10, 5.0, 5, false),
                            (.working, 45, 10, 8.5, 1, true),
                            (.working, 45, 9, 9.0, 1, false),
                            (.working, 45, 8, 9.5, 0, false)
                        ]
                    ),
                    DemoExerciseSpec(
                        id: "deficit-romanian-deadlift",
                        restSeconds: 180,
                        sets: [
                            (.working, 90, 9, 8.5, 1, true),
                            (.working, 90, 8, 9.0, 1, false),
                            (.working, 90, 8, 9.5, 0, false)
                        ]
                    ),
                    DemoExerciseSpec(
                        id: "seated-leg-curl",
                        restSeconds: 90,
                        sets: [
                            (.working, 60, 12, 8.5, 1, true),
                            (.working, 60, 11, 9.0, 1, false),
                            (.failure, 60, 10, 10.0, 0, false)
                        ]
                    ),
                    DemoExerciseSpec(
                        id: "leg-extension",
                        restSeconds: 90,
                        sets: [
                            (.working, 65, 13, 8.5, 1, true),
                            (.working, 65, 12, 9.0, 1, false),
                            (.dropSet, 47.5, 12, 10.0, 0, false)
                        ]
                    ),
                    DemoExerciseSpec(
                        id: "mollets-debout-machine",
                        restSeconds: 75,
                        sets: [
                            (.working, 75, 14, 8.5, 1, true),
                            (.working, 75, 13, 9.0, 1, false),
                            (.working, 75, 12, 9.5, 0, false)
                        ]
                    ),
                    DemoExerciseSpec(
                        id: "crunch-poulie-haute",
                        restSeconds: 75,
                        sets: [
                            (.working, 40, 15, 8.5, 1, true),
                            (.working, 40, 14, 9.0, 1, false),
                            (.working, 40, 12, 9.5, 0, false)
                        ]
                    )
                ]
            )
        ]

        for spec in demoSessions {
            let endedAt = spec.startedAt.addingTimeInterval(TimeInterval(spec.durationMinutes * 60))
            let session = WorkoutSession(
                name: spec.name,
                templateId: nil,
                startedAt: spec.startedAt,
                endedAt: endedAt,
                isCompleted: true,
                notes: spec.notes
            )
            context.insert(session)

            for (exerciseIndex, exSpec) in spec.exercises.enumerated() {
                guard let seed = ExerciseCatalog.seed(for: exSpec.id) else { continue }
                let sessionExercise = SessionExercise(
                    exerciseId: seed.id,
                    exerciseName: seed.name,
                    primaryMuscle: seed.primaryMuscle,
                    equipment: seed.equipment,
                    order: exerciseIndex,
                    restSeconds: exSpec.restSeconds,
                    notes: ""
                )
                context.insert(sessionExercise)
                session.exercises.append(sessionExercise)

                for (setIndex, setSpec) in exSpec.sets.enumerated() {
                    let completedTime = spec.startedAt.addingTimeInterval(
                        TimeInterval((exerciseIndex * 10 + setIndex * 2 + 2) * 60)
                    )
                    let workoutSet = WorkoutSet(
                        order: setIndex,
                        weight: setSpec.weight,
                        reps: setSpec.reps,
                        rpe: setSpec.rpe,
                        rir: setSpec.rir,
                        setType: setSpec.type,
                        isCompleted: true,
                        isPR: setSpec.isPR,
                        completedAt: completedTime
                    )
                    context.insert(workoutSet)
                    sessionExercise.sets.append(workoutSet)
                }
            }
        }

        try? context.save()
    }

    // MARK: - Default Templates

    private static func seedDefaultTemplates(context: ModelContext) {
        let templates: [TemplateSpec] = [
            TemplateSpec(
                name: "Push — Hypertrophie",
                notes: "Volume élevé pecs, deltoïdes latéraux et triceps en tension étirée.",
                colorHex: "#30D158",
                exercises: [
                    ("incline-smith-machine-press", 4, 150, "6-10", "Pause courte en étirement"),
                    ("larsen-press", 3, 150, "8-10", "Sans leg drive, tempo lent"),
                    ("pec-deck-seated-cable-fly", 3, 90, "10-15", "Contrôle l'ouverture"),
                    ("egyptian-lateral-raise", 4, 75, "12-16", "Plan scapulaire"),
                    ("overhead-cable-triceps-extension", 3, 90, "10-14", "Longue portion étirée"),
                    ("jm-press-barre", 3, 120, "8-12", "Contrôle sur le haut du cou")
                ]
            ),
            TemplateSpec(
                name: "Pull — Dos & Bras",
                notes: "Ciblage précis grand dorsal, haut du dos, arrière d'épaule et biceps.",
                colorHex: "#4F8CFF",
                exercises: [
                    ("iliac-lat-pulldown", 3, 120, "8-12", "Unilatéral, coude vers la hanche"),
                    ("chest-supported-t-bar-row", 3, 150, "8-10", "Zéro triche lombaire"),
                    ("sagittal-plane-row", 3, 120, "10-12", "Coudes collés au buste"),
                    ("reverse-pec-deck", 3, 90, "12-16", "Épaules abaissées"),
                    ("bayesian-cable-curl", 3, 90, "10-14", "Coude fixe en arrière"),
                    ("preacher-curl-unilateral", 3, 90, "10-12", "Descente lente")
                ]
            ),
            TemplateSpec(
                name: "Legs — Quad & Ischios",
                notes: "Hypertrophie complète quadriceps, ischios étirés, mollets et gainage.",
                colorHex: "#FF9F0A",
                exercises: [
                    ("pendulum-squat", 3, 180, "8-10", "Flexion de genou maximale"),
                    ("hack-squat", 3, 180, "8-12", "Pieds bas, dos plaqué"),
                    ("deficit-romanian-deadlift", 3, 180, "6-10", "Charnière de hanche propre"),
                    ("seated-leg-curl", 3, 90, "10-14", "Ischios étirés"),
                    ("leg-extension", 3, 90, "12-15", "Pause en contraction"),
                    ("mollets-debout-machine", 4, 75, "10-15", "Pause 2s en étirement"),
                    ("crunch-poulie-haute", 3, 75, "12-15", "Enroule la colonne")
                ]
            ),
            TemplateSpec(
                name: "Upper — Science-Based",
                notes: "Séance haut du corps haute efficacité axée sur la tension mécanique étirée.",
                colorHex: "#BF5AF2",
                exercises: [
                    ("incline-smith-machine-press", 3, 150, "6-10", "Haut des pecs"),
                    ("upper-back-row", 3, 150, "8-12", "Coudes ouverts à 60°"),
                    ("weighted-dips", 3, 150, "6-10", "Buste incliné"),
                    ("kelso-shrugs", 3, 90, "10-14", "Rétraction scapulaire pure"),
                    ("egyptian-lateral-raise", 3, 75, "12-16", "Tension continue"),
                    ("katana-triceps-extension", 3, 90, "10-14", "Extension au-dessus de la tête"),
                    ("bayesian-cable-curl", 3, 90, "10-14", "Amplitude complète")
                ]
            )
        ]

        for spec in templates {
            let template = WorkoutTemplate(
                name: spec.name,
                notes: spec.notes,
                colorHex: spec.colorHex
            )
            context.insert(template)

            for (order, entry) in spec.exercises.enumerated() {
                guard let seed = ExerciseCatalog.seed(for: entry.id) else { continue }
                let item = TemplateExercise(
                    exerciseId: seed.id,
                    exerciseName: seed.name,
                    order: order,
                    defaultSets: entry.sets,
                    defaultRestSeconds: entry.restSeconds,
                    targetReps: entry.targetReps,
                    notes: entry.notes
                )
                context.insert(item)
                template.exercises.append(item)
            }
        }
    }

    // MARK: - Private Spec Types

    private struct TemplateSpec {
        let name: String
        let notes: String
        let colorHex: String
        let exercises: [(id: String, sets: Int, restSeconds: Int, targetReps: String, notes: String)]
    }

    private struct DemoSessionSpec {
        let name: String
        let startedAt: Date
        let durationMinutes: Int
        let notes: String
        let exercises: [DemoExerciseSpec]
    }

    private struct DemoExerciseSpec {
        let id: String
        let restSeconds: Int
        let sets: [(type: SetType, weight: Double, reps: Int, rpe: Double?, rir: Int?, isPR: Bool)]
    }
}
