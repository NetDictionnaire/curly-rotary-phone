import Foundation
import SwiftUI

enum StrengthRank: Int, CaseIterable, Identifiable, Comparable {
    case e = 0
    case d = 1
    case c = 2
    case b = 3
    case a = 4
    case s = 5
    case sPlus = 6

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .e: return "E"
        case .d: return "D"
        case .c: return "C"
        case .b: return "B"
        case .a: return "A"
        case .s: return "S"
        case .sPlus: return "S+"
        }
    }

    var titleFR: String {
        switch self {
        case .e: return "Débutant"
        case .d: return "Initié"
        case .c: return "Intermédiaire"
        case .b: return "Confirmé"
        case .a: return "Avancé"
        case .s: return "Élite"
        case .sPlus: return "Légende"
        }
    }

    var color: Color {
        switch self {
        case .e: return Color(hex: "#7A7A86")
        case .d: return Color(hex: "#8E9BB0")
        case .c: return Color(hex: "#4F8CFF")
        case .b: return Color(hex: "#32C5E9")
        case .a: return Color(hex: "#30D158")
        case .s: return Color(hex: "#FFD60A")
        case .sPlus: return Color(hex: "#FF375F")
        }
    }

    static func < (lhs: StrengthRank, rhs: StrengthRank) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

enum RankModifier: String {
    case minus = "-"
    case none = ""
    case plus = "+"
}

enum RankTrend {
    case up
    case down
    case flat

    var icon: String {
        switch self {
        case .up: return "arrow.up.right"
        case .down: return "arrow.down.right"
        case .flat: return "minus"
        }
    }
}

struct RankEvaluation: Identifiable {
    let id = UUID()
    let rank: StrengthRank
    let modifier: RankModifier
    let trend: RankTrend
    let progressInTier: Double
    let overallProgress: Double
    let nextRank: StrengthRank?
    let estimated1RM: Double
    let bodyweightRatio: Double
    let currentThresholdKg: Double
    let nextThresholdKg: Double?
    let sourceNote: String
    let isEstimated: Bool

    var displayLabel: String {
        rank.label + modifier.rawValue
    }
}

struct ExerciseRankDelta: Identifiable {
    let id: String
    let exerciseName: String
    let primaryMuscle: MuscleGroup
    let previous1RM: Double?
    let new1RM: Double
    let previousEval: RankEvaluation?
    let newEval: RankEvaluation
    let isPR: Bool

    var delta1RM: Double? {
        previous1RM.map { new1RM - $0 }
    }
}

enum StrengthStandards {
    private struct StrengthTable {
        let male: [[Double]]
        let female: [[Double]]

        func interpolatedThresholds(bodyweightKg: Double, sex: BiologicalSex) -> (Double, Double, Double, Double, Double) {
            let rows = sex == .male ? male : female
            guard let first = rows.first, let last = rows.last else {
                return (20, 35, 50, 70, 90)
            }
            if bodyweightKg <= first[0] {
                return (first[1], first[2], first[3], first[4], first[5])
            }
            if bodyweightKg >= last[0] {
                return (last[1], last[2], last[3], last[4], last[5])
            }
            for i in 0..<(rows.count - 1) {
                let low = rows[i]
                let high = rows[i + 1]
                if bodyweightKg >= low[0] && bodyweightKg <= high[0] {
                    let span = max(high[0] - low[0], 0.001)
                    let t = (bodyweightKg - low[0]) / span
                    return (
                        low[1] + (high[1] - low[1]) * t,
                        low[2] + (high[2] - low[2]) * t,
                        low[3] + (high[3] - low[3]) * t,
                        low[4] + (high[4] - low[4]) * t,
                        low[5] + (high[5] - low[5]) * t
                    )
                }
            }
            return (last[1], last[2], last[3], last[4], last[5])
        }
    }

    private struct StandardMapping {
        let tableKey: String
        let multiplier: Double
        let isEstimated: Bool
        let sourceNote: String
    }

    // MARK: - Public API

    static func evaluate(
        exerciseId: String,
        primaryMuscle: MuscleGroup = .chest,
        equipment: Equipment = .barbell,
        estimated1RM: Double,
        bodyweightKg: Double,
        sex: BiologicalSex,
        previous1RM: Double? = nil
    ) -> RankEvaluation {
        let safeBW = max(bodyweightKg, 30.0)
        let safe1RM = max(estimated1RM, 0.0)
        let mapping = exerciseMappings[exerciseId] ?? fallbackMapping(primaryMuscle: primaryMuscle, equipment: equipment)
        let table = tables[mapping.tableKey] ?? tables["bench-press"]!
        let base = table.interpolatedThresholds(bodyweightKg: safeBW, sex: sex)
        let m = mapping.multiplier

        let beg = base.0 * m
        let nov = base.1 * m
        let inter = base.2 * m
        let adv = base.3 * m
        let elite = base.4 * m
        let eCap = beg * 0.85
        let dCap = max(eCap + 0.01, nov * 1.05)
        let cCap = max(dCap + 0.01, inter * 1.05)
        let bCap = max(cCap + 0.01, adv * 1.00)
        let aCap = max(bCap + 0.01, elite * 0.96)
        let sCap = max(aCap + 0.01, elite * 1.12)

        let rank: StrengthRank
        let progressInTier: Double
        let nextRank: StrengthRank?
        let currentThresholdKg: Double
        let nextThresholdKg: Double?

        if safe1RM < eCap {
            rank = .e
            currentThresholdKg = 0
            nextThresholdKg = eCap
            nextRank = .d
            progressInTier = clamp(safe1RM / max(eCap, 0.01))
        } else if safe1RM < dCap {
            rank = .d
            currentThresholdKg = eCap
            nextThresholdKg = dCap
            nextRank = .c
            progressInTier = clamp((safe1RM - eCap) / max(dCap - eCap, 0.01))
        } else if safe1RM < cCap {
            rank = .c
            currentThresholdKg = dCap
            nextThresholdKg = cCap
            nextRank = .b
            progressInTier = clamp((safe1RM - dCap) / max(cCap - dCap, 0.01))
        } else if safe1RM < bCap {
            rank = .b
            currentThresholdKg = cCap
            nextThresholdKg = bCap
            nextRank = .a
            progressInTier = clamp((safe1RM - cCap) / max(bCap - cCap, 0.01))
        } else if safe1RM < aCap {
            rank = .a
            currentThresholdKg = bCap
            nextThresholdKg = aCap
            nextRank = .s
            progressInTier = clamp((safe1RM - bCap) / max(aCap - bCap, 0.01))
        } else if safe1RM < sCap {
            rank = .s
            currentThresholdKg = aCap
            nextThresholdKg = sCap
            nextRank = .sPlus
            progressInTier = clamp((safe1RM - aCap) / max(sCap - aCap, 0.01))
        } else {
            rank = .sPlus
            currentThresholdKg = sCap
            nextThresholdKg = nil
            nextRank = nil
            progressInTier = clamp((safe1RM - sCap) / max(sCap * 0.18, 1.0))
        }

        let overallProgress = clamp((Double(rank.rawValue) + progressInTier) / Double(StrengthRank.allCases.count))

        let modifier: RankModifier
        if rank == .sPlus {
            modifier = .none
        } else if progressInTier < 0.22 {
            modifier = .minus
        } else if progressInTier > 0.78 {
            modifier = .plus
        } else {
            modifier = .none
        }

        let trend: RankTrend
        if let previous1RM {
            let delta = safe1RM - previous1RM
            if delta > 0.2 {
                trend = .up
            } else if delta < -0.2 {
                trend = .down
            } else if progressInTier > 0.78 {
                trend = .up
            } else if progressInTier < 0.22 {
                trend = .down
            } else {
                trend = .flat
            }
        } else if progressInTier > 0.78 {
            trend = .up
        } else if progressInTier < 0.22 {
            trend = .down
        } else {
            trend = .flat
        }

        return RankEvaluation(
            rank: rank,
            modifier: modifier,
            trend: trend,
            progressInTier: progressInTier,
            overallProgress: overallProgress,
            nextRank: nextRank,
            estimated1RM: safe1RM,
            bodyweightRatio: safe1RM / safeBW,
            currentThresholdKg: currentThresholdKg,
            nextThresholdKg: nextThresholdKg,
            sourceNote: mapping.sourceNote,
            isEstimated: mapping.isEstimated
        )
    }

    static func evaluateExerciseBest(
        exercise: Exercise,
        in sessions: [WorkoutSession],
        bodyweightKg: Double,
        sex: BiologicalSex,
        formula: OneRMFormula = .epley
    ) -> RankEvaluation? {
        let history = StatsCalculator.exerciseHistory(for: exercise.id, formula: formula, in: sessions)
        guard !history.isEmpty else { return nil }

        let best = history.map(\.estimated1RM).max() ?? 0
        guard best > 0 else { return nil }

        let previousBest = history.count >= 2 ? history[history.count - 2].estimated1RM : nil
        return evaluate(
            exerciseId: exercise.id,
            primaryMuscle: exercise.primaryMuscle,
            equipment: exercise.equipment,
            estimated1RM: best,
            bodyweightKg: bodyweightKg,
            sex: sex,
            previous1RM: previousBest
        )
    }

    static func evaluateSessionDeltas(
        session: WorkoutSession,
        allSessions: [WorkoutSession],
        bodyweightKg: Double,
        sex: BiologicalSex,
        formula: OneRMFormula = .epley
    ) -> [ExerciseRankDelta] {
        var bestBeforeByExercise: [String: Double] = [:]
        for other in allSessions where other.isCompleted && other.id != session.id {
            for exercise in other.exercises {
                let completedSets = exercise.sets.filter(\.isCompleted)
                let workingSets = completedSets.filter { $0.setType != .warmup }
                let relevant = workingSets.isEmpty ? completedSets : workingSets
                for set in relevant where set.weight > 0 && set.reps > 0 {
                    let score = StatsCalculator.estimated1RM(weight: set.weight, reps: set.reps, formula: formula)
                    if score > (bestBeforeByExercise[exercise.exerciseId] ?? 0) {
                        bestBeforeByExercise[exercise.exerciseId] = score
                    }
                }
            }
        }

        var deltas: [ExerciseRankDelta] = []
        for exercise in session.sortedExercises {
            let completedSets = exercise.sortedSets.filter(\.isCompleted)
            let workingSets = completedSets.filter { $0.setType != .warmup }
            let relevant = workingSets.isEmpty ? completedSets : workingSets
            let validSets = relevant.filter { $0.weight > 0 && $0.reps > 0 }
            guard !validSets.isEmpty else { continue }

            let new1RM = validSets
                .map { StatsCalculator.estimated1RM(weight: $0.weight, reps: $0.reps, formula: formula) }
                .max() ?? 0
            guard new1RM > 0 else { continue }

            let previous1RM = bestBeforeByExercise[exercise.exerciseId]
            let previousEval = previous1RM.map {
                evaluate(
                    exerciseId: exercise.exerciseId,
                    primaryMuscle: exercise.primaryMuscle,
                    equipment: exercise.equipment,
                    estimated1RM: $0,
                    bodyweightKg: bodyweightKg,
                    sex: sex
                )
            }
            let newEval = evaluate(
                exerciseId: exercise.exerciseId,
                primaryMuscle: exercise.primaryMuscle,
                equipment: exercise.equipment,
                estimated1RM: new1RM,
                bodyweightKg: bodyweightKg,
                sex: sex,
                previous1RM: previous1RM
            )
            let isPR = (previous1RM.map { new1RM > $0 } ?? false) || validSets.contains(where: \.isPR)

            deltas.append(
                ExerciseRankDelta(
                    id: exercise.exerciseId,
                    exerciseName: exercise.exerciseName,
                    primaryMuscle: exercise.primaryMuscle,
                    previous1RM: previous1RM,
                    new1RM: new1RM,
                    previousEval: previousEval,
                    newEval: newEval,
                    isPR: isPR
                )
            )
        }

        return deltas
    }

    static func muscleRanks(
        in sessions: [WorkoutSession],
        bodyweightKg: Double,
        sex: BiologicalSex
    ) -> [(muscle: MuscleGroup, eval: RankEvaluation)] {
        let bestByExercise = bestExercises(in: sessions)
        var results: [(muscle: MuscleGroup, eval: RankEvaluation)] = []

        for muscle in MuscleGroup.allCases {
            let entries = bestByExercise.values.filter { $0.muscle == muscle }
            guard !entries.isEmpty else { continue }

            let evals = entries.map {
                evaluate(
                    exerciseId: $0.exerciseId,
                    primaryMuscle: $0.muscle,
                    equipment: $0.equipment,
                    estimated1RM: $0.best1RM,
                    bodyweightKg: bodyweightKg,
                    sex: sex,
                    previous1RM: $0.previous1RM
                )
            }
            let avgOverall = evals.map(\.overallProgress).reduce(0, +) / Double(evals.count)
            let avgRatio = evals.map(\.bodyweightRatio).reduce(0, +) / Double(evals.count)
            let summary = aggregateEvaluation(
                overallProgress: avgOverall,
                averageRatio: avgRatio,
                sourceNote: "\(evals.count) exo\(evals.count > 1 ? "s" : "") évalué\(evals.count > 1 ? "s" : "")"
            )
            results.append((muscle: muscle, eval: summary))
        }

        return results
    }

    static func overallRank(
        in sessions: [WorkoutSession],
        bodyweightKg: Double,
        sex: BiologicalSex
    ) -> RankEvaluation? {
        let muscles = muscleRanks(in: sessions, bodyweightKg: bodyweightKg, sex: sex)
        guard !muscles.isEmpty else { return nil }

        let avgOverall = muscles.map(\.eval.overallProgress).reduce(0, +) / Double(muscles.count)
        let avgRatio = muscles.map(\.eval.bodyweightRatio).reduce(0, +) / Double(muscles.count)
        return aggregateEvaluation(
            overallProgress: avgOverall,
            averageRatio: avgRatio,
            sourceNote: "Moyenne de \(muscles.count) groupe\(muscles.count > 1 ? "s" : "") musculaire\(muscles.count > 1 ? "s" : "")"
        )
    }

    // MARK: - Helpers

    private struct ExerciseAggregate {
        let exerciseId: String
        let muscle: MuscleGroup
        let equipment: Equipment
        var best1RM: Double
        var previous1RM: Double?
    }

    private static func bestExercises(in sessions: [WorkoutSession]) -> [String: ExerciseAggregate] {
        let completed = sessions
            .filter(\.isCompleted)
            .sorted { ($0.endedAt ?? $0.startedAt) < ($1.endedAt ?? $1.startedAt) }

        var aggregates: [String: ExerciseAggregate] = [:]

        for session in completed {
            var sessionBest: [String: (score: Double, muscle: MuscleGroup, equipment: Equipment)] = [:]
            for exercise in session.exercises {
                let completedSets = exercise.sets.filter(\.isCompleted)
                let workingSets = completedSets.filter { $0.setType != .warmup }
                let relevant = workingSets.isEmpty ? completedSets : workingSets
                guard let top = relevant
                    .filter({ $0.weight > 0 && $0.reps > 0 })
                    .map({ StatsCalculator.estimated1RM(weight: $0.weight, reps: $0.reps, formula: .epley) })
                    .max(), top > 0 else { continue }

                if let existing = sessionBest[exercise.exerciseId] {
                    if top > existing.score {
                        sessionBest[exercise.exerciseId] = (top, exercise.primaryMuscle, exercise.equipment)
                    }
                } else {
                    sessionBest[exercise.exerciseId] = (top, exercise.primaryMuscle, exercise.equipment)
                }
            }

            for (exerciseId, entry) in sessionBest {
                if var agg = aggregates[exerciseId] {
                    agg.previous1RM = agg.best1RM
                    agg.best1RM = max(agg.best1RM, entry.score)
                    aggregates[exerciseId] = agg
                } else {
                    aggregates[exerciseId] = ExerciseAggregate(
                        exerciseId: exerciseId,
                        muscle: entry.muscle,
                        equipment: entry.equipment,
                        best1RM: entry.score,
                        previous1RM: nil
                    )
                }
            }
        }

        return aggregates
    }

    private static func aggregateEvaluation(
        overallProgress: Double,
        averageRatio: Double,
        sourceNote: String
    ) -> RankEvaluation {
        let count = Double(StrengthRank.allCases.count)
        let clamped = clamp(overallProgress)
        let scaled = clamped * count
        let rawIndex = min(StrengthRank.allCases.count - 1, max(0, Int(floor(scaled))))
        let rank = StrengthRank(rawValue: rawIndex) ?? .e
        let progressInTier = clamp(scaled - Double(rawIndex))
        let nextRank = StrengthRank(rawValue: rawIndex + 1)

        let modifier: RankModifier
        if rank == .sPlus {
            modifier = .none
        } else if progressInTier < 0.22 {
            modifier = .minus
        } else if progressInTier > 0.78 {
            modifier = .plus
        } else {
            modifier = .none
        }

        let trend: RankTrend
        if progressInTier > 0.78 {
            trend = .up
        } else if progressInTier < 0.22 {
            trend = .down
        } else {
            trend = .flat
        }

        return RankEvaluation(
            rank: rank,
            modifier: modifier,
            trend: trend,
            progressInTier: progressInTier,
            overallProgress: clamped,
            nextRank: nextRank,
            estimated1RM: 0,
            bodyweightRatio: averageRatio,
            currentThresholdKg: 0,
            nextThresholdKg: nil,
            sourceNote: sourceNote,
            isEstimated: true
        )
    }

    private static func fallbackMapping(primaryMuscle: MuscleGroup, equipment: Equipment) -> StandardMapping {
        switch (primaryMuscle, equipment) {
        case (.chest, .barbell):
            return StandardMapping(tableKey: "bench-press", multiplier: 1.0, isEstimated: true, sourceNote: "Est. exercice personnalisé (base couché barre)")
        case (.chest, .dumbbell):
            return StandardMapping(tableKey: "dumbbell-bench-press", multiplier: 1.0, isEstimated: true, sourceNote: "Est. exercice personnalisé (base couché haltères)")
        case (.chest, .cable):
            return StandardMapping(tableKey: "cable-fly", multiplier: 1.0, isEstimated: true, sourceNote: "Est. exercice personnalisé (base fly poulie)")
        case (.chest, .machine):
            return StandardMapping(tableKey: "smith-machine-bench-press", multiplier: 1.0, isEstimated: true, sourceNote: "Est. exercice personnalisé (base chest machine)")
        case (.chest, .bodyweight):
            return StandardMapping(tableKey: "bench-press", multiplier: 0.60, isEstimated: true, sourceNote: "Est. exercice personnalisé (base poids du corps pecs)")
        case (.back, .barbell):
            return StandardMapping(tableKey: "bent-over-row", multiplier: 1.0, isEstimated: true, sourceNote: "Est. exercice personnalisé (base rowing barre)")
        case (.back, .dumbbell):
            return StandardMapping(tableKey: "dumbbell-row", multiplier: 1.0, isEstimated: true, sourceNote: "Est. exercice personnalisé (base rowing haltère)")
        case (.back, .cable):
            return StandardMapping(tableKey: "seated-cable-row", multiplier: 1.0, isEstimated: true, sourceNote: "Est. exercice personnalisé (base tirage poulie)")
        case (.back, .machine):
            return StandardMapping(tableKey: "machine-row", multiplier: 1.0, isEstimated: true, sourceNote: "Est. exercice personnalisé (base rowing machine)")
        case (.back, .bodyweight):
            return StandardMapping(tableKey: "lat-pulldown", multiplier: 0.55, isEstimated: true, sourceNote: "Est. exercice personnalisé (base traction lestée)")
        case (.shoulders, .barbell):
            return StandardMapping(tableKey: "shoulder-press", multiplier: 1.0, isEstimated: true, sourceNote: "Est. exercice personnalisé (base OHP barre)")
        case (.shoulders, .dumbbell):
            return StandardMapping(tableKey: "dumbbell-lateral-raise", multiplier: 1.0, isEstimated: true, sourceNote: "Est. exercice personnalisé (base haltères épaule)")
        case (.shoulders, .cable):
            return StandardMapping(tableKey: "cable-lateral-raise", multiplier: 1.0, isEstimated: true, sourceNote: "Est. exercice personnalisé (base élév. lat. poulie)")
        case (.shoulders, .machine):
            return StandardMapping(tableKey: "machine-shoulder-press", multiplier: 1.0, isEstimated: true, sourceNote: "Est. exercice personnalisé (base press machine)")
        case (.shoulders, .bodyweight):
            return StandardMapping(tableKey: "shoulder-press", multiplier: 0.65, isEstimated: true, sourceNote: "Est. exercice personnalisé (base pike push-up)")
        case (.arms, .barbell):
            return StandardMapping(tableKey: "ez-bar-curl", multiplier: 1.0, isEstimated: true, sourceNote: "Est. exercice personnalisé (base curl barre)")
        case (.arms, .dumbbell):
            return StandardMapping(tableKey: "dumbbell-curl", multiplier: 1.0, isEstimated: true, sourceNote: "Est. exercice personnalisé (base curl haltère)")
        case (.arms, .cable):
            return StandardMapping(tableKey: "tricep-pushdown", multiplier: 1.0, isEstimated: true, sourceNote: "Est. exercice personnalisé (base poulie bras)")
        case (.arms, .machine):
            return StandardMapping(tableKey: "preacher-curl", multiplier: 1.0, isEstimated: true, sourceNote: "Est. exercice personnalisé (base machine bras)")
        case (.arms, .bodyweight):
            return StandardMapping(tableKey: "close-grip-bench-press", multiplier: 0.48, isEstimated: true, sourceNote: "Est. exercice personnalisé (base dips lestés)")
        case (.legs, .barbell):
            return StandardMapping(tableKey: "squat", multiplier: 1.0, isEstimated: true, sourceNote: "Est. exercice personnalisé (base squat barre)")
        case (.legs, .dumbbell):
            return StandardMapping(tableKey: "dumbbell-romanian-deadlift", multiplier: 1.0, isEstimated: true, sourceNote: "Est. exercice personnalisé (base jambes haltères)")
        case (.legs, .cable):
            return StandardMapping(tableKey: "hip-thrust", multiplier: 0.30, isEstimated: true, sourceNote: "Est. exercice personnalisé (base poulie jambes)")
        case (.legs, .machine):
            return StandardMapping(tableKey: "leg-extension", multiplier: 1.0, isEstimated: true, sourceNote: "Est. exercice personnalisé (base machine jambes)")
        case (.legs, .bodyweight):
            return StandardMapping(tableKey: "lying-leg-curl", multiplier: 0.70, isEstimated: true, sourceNote: "Est. exercice personnalisé (base poids du corps jambes)")
        case (.abs, _):
            return StandardMapping(tableKey: "cable-crunch", multiplier: 0.65, isEstimated: true, sourceNote: "Est. exercice personnalisé (base abdos)")
        }
    }

    private static func clamp(_ value: Double) -> Double {
        min(max(value, 0.0), 1.0)
    }

    // MARK: - Strength Level Tables (kg, [BW, Beg, Nov, Int, Adv, Elite])

    private static let tables: [String: StrengthTable] = [
        "barbell-curl": StrengthTable(male: [[50, 11, 19, 30, 43, 58], [60, 15, 24, 36, 50, 66], [70, 18, 28, 41, 57, 74], [80, 22, 33, 46, 63, 80], [90, 25, 36, 51, 68, 87], [100, 28, 40, 55, 73, 92], [110, 31, 44, 60, 78, 97], [120, 34, 47, 63, 82, 102]], female: [[50, 6, 12, 20, 31, 43], [60, 8, 14, 23, 34, 47], [70, 9, 16, 26, 37, 51], [80, 11, 18, 28, 40, 54], [90, 12, 20, 30, 43, 57], [100, 13, 21, 32, 45, 59], [110, 14, 23, 34, 47, 62], [120, 15, 24, 36, 49, 64]]),
        "barbell-shrug": StrengthTable(male: [[50, 19, 39, 68, 106, 149], [60, 30, 55, 89, 130, 178], [70, 42, 70, 108, 154, 205], [80, 53, 85, 126, 175, 230], [90, 65, 99, 143, 195, 253], [100, 76, 113, 159, 214, 274], [110, 86, 126, 175, 232, 294], [120, 97, 138, 190, 249, 313]], female: [[50, 12, 28, 51, 82, 119], [60, 17, 35, 61, 95, 134], [70, 22, 42, 71, 106, 147], [80, 27, 49, 79, 117, 159], [90, 31, 55, 87, 126, 170], [100, 36, 61, 94, 135, 181], [110, 40, 66, 101, 143, 190], [120, 44, 72, 108, 151, 199]]),
        "bench-press": StrengthTable(male: [[50, 27, 41, 58, 78, 101], [60, 37, 53, 72, 95, 119], [70, 47, 64, 85, 110, 136], [80, 56, 75, 98, 124, 151], [90, 65, 85, 109, 137, 165], [100, 73, 95, 120, 149, 179], [110, 81, 104, 131, 160, 191], [120, 89, 113, 140, 171, 203]], female: [[50, 14, 25, 40, 58, 79], [60, 19, 31, 47, 66, 88], [70, 22, 36, 53, 74, 96], [80, 26, 40, 59, 80, 104], [90, 30, 45, 64, 86, 111], [100, 33, 49, 69, 92, 117], [110, 36, 53, 73, 97, 123], [120, 39, 56, 77, 102, 128]]),
        "bent-over-row": StrengthTable(male: [[50, 23, 36, 52, 72, 94], [60, 31, 46, 65, 87, 111], [70, 40, 56, 77, 101, 127], [80, 48, 66, 88, 114, 141], [90, 56, 75, 99, 125, 154], [100, 63, 84, 108, 136, 166], [110, 70, 92, 118, 147, 178], [120, 77, 100, 127, 157, 188]], female: [[50, 15, 25, 38, 54, 72], [60, 18, 29, 43, 59, 78], [70, 20, 32, 46, 64, 83], [80, 23, 35, 50, 68, 87], [90, 25, 37, 53, 71, 91], [100, 27, 40, 56, 74, 95], [110, 29, 42, 58, 78, 99], [120, 30, 44, 61, 80, 102]]),
        "bulgarian-split-squat": StrengthTable(male: [[50, 5, 17, 36, 62, 94], [60, 10, 25, 47, 77, 112], [70, 15, 33, 58, 90, 128], [80, 21, 41, 68, 103, 143], [90, 26, 48, 78, 115, 157], [100, 32, 55, 87, 126, 170], [110, 37, 62, 96, 136, 182], [120, 42, 69, 104, 146, 193]], female: [[50, 8, 18, 32, 50, 72], [60, 10, 20, 36, 55, 77], [70, 12, 23, 39, 59, 82], [80, 13, 25, 42, 63, 87], [90, 15, 27, 45, 66, 90], [100, 16, 29, 47, 69, 94], [110, 18, 31, 49, 72, 97], [120, 19, 33, 52, 74, 100]]),
        "cable-crunch": StrengthTable(male: [[50, 15, 29, 49, 75, 104], [60, 19, 34, 56, 83, 113], [70, 22, 39, 62, 90, 122], [80, 26, 44, 68, 97, 130], [90, 29, 48, 73, 103, 136], [100, 32, 51, 77, 108, 143], [110, 34, 55, 82, 113, 149], [120, 37, 58, 86, 118, 154]], female: [[50, 13, 25, 43, 64, 89], [60, 15, 29, 47, 70, 95], [70, 17, 31, 50, 74, 101], [80, 19, 34, 54, 78, 105], [90, 21, 36, 57, 81, 109], [100, 23, 39, 59, 85, 113], [110, 24, 41, 62, 88, 116], [120, 26, 42, 64, 90, 120]]),
        "cable-curl": StrengthTable(male: [[50, 10, 20, 35, 53, 74], [60, 13, 25, 41, 61, 83], [70, 17, 29, 46, 67, 91], [80, 20, 33, 51, 73, 98], [90, 23, 37, 56, 79, 104], [100, 25, 41, 60, 84, 110], [110, 28, 44, 64, 89, 116], [120, 31, 47, 68, 93, 121]], female: [[50, 6, 13, 22, 34, 48], [60, 7, 15, 24, 37, 51], [70, 9, 16, 27, 40, 55], [80, 10, 18, 29, 42, 57], [90, 11, 19, 31, 44, 60], [100, 12, 21, 32, 47, 62], [110, 13, 22, 34, 48, 65], [120, 14, 23, 35, 50, 67]]),
        "cable-fly": StrengthTable(male: [[50, 2, 9, 21, 38, 60], [60, 4, 12, 26, 46, 69], [70, 6, 16, 31, 52, 77], [80, 8, 19, 36, 58, 84], [90, 10, 23, 41, 64, 91], [100, 13, 26, 45, 69, 98], [110, 15, 29, 49, 74, 104], [120, 17, 32, 53, 79, 109]], female: [[50, 2, 7, 15, 26, 39], [60, 3, 9, 18, 29, 43], [70, 4, 10, 19, 31, 46], [80, 5, 12, 21, 34, 48], [90, 6, 13, 23, 36, 51], [100, 7, 14, 24, 38, 53], [110, 7, 15, 26, 39, 55], [120, 8, 16, 27, 41, 57]]),
        "cable-lateral-raise": StrengthTable(male: [[50, 1, 5, 11, 20, 31], [60, 2, 6, 13, 22, 34], [70, 2, 7, 14, 25, 37], [80, 3, 8, 16, 27, 39], [90, 4, 9, 18, 29, 41], [100, 4, 10, 19, 30, 44], [110, 5, 11, 20, 32, 46], [120, 6, 12, 22, 34, 47]], female: [[50, 2, 5, 9, 16, 23], [60, 2, 5, 10, 17, 25], [70, 2, 6, 11, 18, 26], [80, 3, 6, 12, 19, 27], [90, 3, 7, 13, 20, 28], [100, 4, 8, 13, 21, 29], [110, 4, 8, 14, 21, 30], [120, 4, 8, 14, 22, 31]]),
        "cable-overhead-tricep-extension": StrengthTable(male: [[50, 5, 13, 25, 41, 60], [60, 8, 18, 31, 49, 70], [70, 11, 22, 37, 57, 79], [80, 14, 26, 43, 64, 87], [90, 18, 31, 48, 70, 94], [100, 21, 35, 53, 76, 101], [110, 24, 38, 58, 81, 108], [120, 26, 42, 62, 87, 114]], female: [[50, 4, 10, 18, 29, 41], [60, 6, 12, 20, 32, 45], [70, 7, 13, 23, 34, 48], [80, 8, 15, 25, 37, 51], [90, 9, 16, 26, 39, 53], [100, 10, 18, 28, 41, 56], [110, 11, 19, 30, 43, 58], [120, 12, 20, 31, 45, 60]]),
        "cable-shrug": StrengthTable(male: [[50, 26, 48, 80, 119, 164], [60, 31, 55, 88, 129, 176], [70, 35, 61, 96, 139, 187], [80, 40, 67, 103, 147, 196], [90, 43, 72, 109, 154, 205], [100, 47, 77, 115, 161, 213], [110, 51, 81, 120, 167, 220], [120, 54, 85, 125, 173, 226]], female: [[50, 12, 26, 48, 77, 110], [60, 14, 30, 53, 82, 117], [70, 16, 32, 56, 87, 122], [80, 18, 35, 60, 91, 128], [90, 19, 38, 63, 95, 132], [100, 21, 40, 66, 99, 136], [110, 22, 42, 69, 102, 140], [120, 24, 44, 71, 105, 144]]),
        "chest-supported-dumbbell-row": StrengthTable(male: [[50, 6, 12, 22, 34, 49], [60, 9, 16, 27, 41, 57], [70, 12, 20, 32, 47, 64], [80, 14, 24, 37, 53, 71], [90, 17, 28, 42, 58, 77], [100, 20, 31, 46, 63, 82], [110, 23, 35, 50, 68, 88], [120, 25, 38, 54, 72, 93]], female: [[50, 6, 11, 18, 27, 37], [60, 7, 13, 20, 30, 40], [70, 8, 14, 22, 32, 43], [80, 9, 16, 24, 34, 45], [90, 10, 17, 25, 36, 47], [100, 11, 18, 27, 37, 49], [110, 12, 19, 28, 39, 51], [120, 13, 20, 29, 40, 53]]),
        "close-grip-bench-press": StrengthTable(male: [[50, 25, 37, 52, 69, 88], [60, 35, 49, 66, 86, 107], [70, 45, 61, 80, 101, 124], [80, 55, 72, 93, 116, 140], [90, 64, 83, 105, 129, 155], [100, 73, 93, 116, 142, 169], [110, 82, 103, 127, 154, 182], [120, 90, 112, 137, 165, 194]], female: [[50, 16, 26, 39, 55, 72], [60, 20, 31, 46, 63, 82], [70, 24, 37, 52, 70, 90], [80, 28, 41, 58, 77, 97], [90, 32, 46, 63, 83, 104], [100, 36, 50, 68, 88, 110], [110, 39, 54, 73, 94, 116], [120, 42, 58, 77, 99, 122]]),
        "deadlift": StrengthTable(male: [[50, 46, 68, 96, 129, 164], [60, 61, 86, 117, 153, 191], [70, 75, 103, 137, 175, 216], [80, 89, 119, 155, 196, 239], [90, 102, 134, 172, 215, 260], [100, 114, 148, 188, 232, 279], [110, 126, 161, 203, 249, 298], [120, 137, 174, 217, 265, 315]], female: [[50, 34, 52, 76, 105, 136], [60, 40, 60, 86, 116, 149], [70, 46, 68, 95, 126, 160], [80, 52, 74, 102, 135, 170], [90, 57, 80, 109, 143, 180], [100, 61, 86, 116, 151, 188], [110, 66, 91, 122, 158, 196], [120, 70, 96, 128, 164, 203]]),
        "decline-bench-press": StrengthTable(male: [[50, 25, 40, 59, 81, 105], [60, 36, 53, 75, 99, 127], [70, 47, 66, 90, 117, 146], [80, 58, 79, 104, 133, 164], [90, 68, 90, 117, 148, 181], [100, 77, 101, 130, 162, 197], [110, 87, 112, 142, 176, 211], [120, 96, 122, 154, 189, 225]], female: [[50, 14, 26, 42, 62, 85], [60, 19, 32, 50, 71, 95], [70, 23, 37, 56, 79, 104], [80, 27, 42, 62, 86, 113], [90, 30, 47, 68, 93, 120], [100, 34, 51, 73, 99, 127], [110, 37, 55, 78, 104, 133], [120, 40, 59, 82, 110, 139]]),
        "dumbbell-bench-press": StrengthTable(male: [[50, 9, 16, 24, 35, 47], [60, 13, 20, 30, 42, 55], [70, 16, 24, 35, 48, 62], [80, 19, 28, 40, 53, 68], [90, 22, 32, 44, 58, 74], [100, 25, 36, 48, 63, 79], [110, 28, 39, 52, 68, 84], [120, 31, 42, 56, 72, 89]], female: [[50, 5, 10, 16, 25, 34], [60, 7, 12, 19, 28, 38], [70, 8, 14, 21, 30, 41], [80, 9, 15, 23, 33, 44], [90, 10, 17, 25, 35, 46], [100, 12, 18, 27, 37, 48], [110, 13, 20, 28, 39, 51], [120, 14, 21, 30, 41, 53]]),
        "dumbbell-calf-raise": StrengthTable(male: [[50, 3, 11, 23, 40, 61], [60, 5, 14, 28, 47, 69], [70, 7, 17, 33, 53, 76], [80, 9, 21, 37, 58, 83], [90, 12, 24, 41, 63, 89], [100, 14, 27, 45, 68, 94], [110, 15, 29, 48, 72, 99], [120, 17, 32, 52, 76, 104]], female: [[50, 4, 10, 20, 32, 46], [60, 5, 12, 21, 34, 49], [70, 6, 13, 23, 36, 51], [80, 7, 14, 25, 38, 54], [90, 7, 15, 26, 40, 56], [100, 8, 16, 27, 41, 57], [110, 9, 17, 28, 43, 59], [120, 9, 18, 29, 44, 60]]),
        "dumbbell-curl": StrengthTable(male: [[50, 4, 9, 15, 23, 32], [60, 6, 11, 18, 26, 36], [70, 7, 12, 20, 29, 39], [80, 8, 14, 22, 32, 42], [90, 9, 16, 24, 34, 45], [100, 11, 17, 26, 36, 48], [110, 12, 19, 28, 38, 50], [120, 13, 20, 29, 40, 52]], female: [[50, 3, 6, 11, 16, 22], [60, 4, 7, 12, 18, 24], [70, 4, 8, 13, 19, 26], [80, 5, 9, 14, 20, 27], [90, 6, 10, 15, 22, 29], [100, 6, 10, 16, 23, 30], [110, 7, 11, 17, 24, 31], [120, 7, 12, 18, 25, 32]]),
        "dumbbell-lateral-raise": StrengthTable(male: [[50, 2, 6, 11, 18, 26], [60, 3, 7, 13, 20, 29], [70, 4, 9, 15, 23, 32], [80, 5, 10, 16, 25, 34], [90, 6, 11, 18, 27, 37], [100, 7, 12, 19, 28, 39], [110, 8, 13, 21, 30, 40], [120, 8, 14, 22, 32, 42]], female: [[50, 3, 5, 8, 12, 16], [60, 3, 6, 9, 13, 17], [70, 3, 6, 9, 14, 18], [80, 4, 6, 10, 14, 19], [90, 4, 7, 10, 15, 20], [100, 4, 7, 11, 15, 20], [110, 5, 8, 11, 16, 21], [120, 5, 8, 12, 16, 21]]),
        "dumbbell-romanian-deadlift": StrengthTable(male: [[50, 9, 17, 27, 41, 56], [60, 12, 21, 33, 48, 65], [70, 16, 26, 39, 55, 72], [80, 19, 30, 44, 61, 79], [90, 22, 34, 48, 66, 85], [100, 25, 37, 53, 71, 91], [110, 28, 41, 57, 76, 97], [120, 31, 44, 61, 81, 102]], female: [[50, 9, 16, 25, 36, 49], [60, 10, 17, 27, 39, 52], [70, 11, 19, 29, 41, 54], [80, 12, 20, 30, 43, 56], [90, 13, 21, 32, 44, 58], [100, 14, 22, 33, 46, 60], [110, 15, 23, 34, 47, 62], [120, 16, 24, 36, 49, 63]]),
        "dumbbell-row": StrengthTable(male: [[50, 8, 16, 26, 38, 52], [60, 12, 21, 32, 46, 61], [70, 16, 25, 38, 53, 69], [80, 19, 30, 43, 59, 76], [90, 23, 34, 48, 65, 83], [100, 26, 38, 53, 70, 89], [110, 29, 42, 57, 75, 95], [120, 32, 45, 62, 80, 100]], female: [[50, 8, 12, 19, 27, 36], [60, 9, 14, 21, 29, 38], [70, 10, 15, 23, 31, 41], [80, 11, 17, 24, 33, 43], [90, 12, 18, 26, 35, 45], [100, 13, 19, 27, 36, 46], [110, 13, 20, 28, 37, 48], [120, 14, 21, 29, 39, 49]]),
        "dumbbell-shoulder-press": StrengthTable(male: [[50, 7, 12, 19, 27, 36], [60, 10, 15, 23, 32, 43], [70, 12, 19, 27, 37, 48], [80, 15, 22, 31, 42, 54], [90, 18, 25, 35, 46, 59], [100, 20, 28, 39, 50, 63], [110, 23, 31, 42, 54, 67], [120, 25, 34, 45, 58, 71]], female: [[50, 5, 8, 13, 18, 25], [60, 6, 10, 15, 20, 27], [70, 7, 11, 16, 22, 29], [80, 8, 12, 17, 24, 31], [90, 9, 13, 19, 25, 32], [100, 9, 14, 20, 27, 34], [110, 10, 15, 21, 28, 35], [120, 11, 16, 22, 29, 37]]),
        "dumbbell-tricep-extension": StrengthTable(male: [[50, 2, 6, 12, 22, 33], [60, 3, 8, 16, 26, 38], [70, 5, 10, 19, 30, 42], [80, 6, 12, 22, 33, 47], [90, 7, 14, 24, 37, 51], [100, 9, 16, 27, 40, 54], [110, 10, 18, 29, 43, 58], [120, 12, 20, 32, 45, 61]], female: [[50, 3, 6, 10, 16, 22], [60, 3, 7, 11, 17, 24], [70, 4, 7, 12, 18, 25], [80, 4, 8, 13, 20, 27], [90, 5, 9, 14, 21, 28], [100, 5, 10, 15, 22, 29], [110, 6, 10, 16, 23, 30], [120, 6, 11, 16, 23, 31]]),
        "ez-bar-curl": StrengthTable(male: [[50, 14, 21, 31, 42, 55], [60, 18, 26, 37, 49, 62], [70, 21, 31, 42, 55, 69], [80, 25, 35, 46, 60, 75], [90, 28, 38, 51, 65, 80], [100, 31, 42, 55, 70, 85], [110, 34, 45, 59, 74, 90], [120, 37, 48, 62, 78, 95]], female: [[50, 9, 14, 22, 31, 40], [60, 11, 17, 25, 35, 45], [70, 13, 20, 28, 38, 49], [80, 15, 22, 31, 41, 53], [90, 17, 24, 33, 44, 56], [100, 19, 26, 36, 47, 59], [110, 20, 28, 38, 49, 62], [120, 22, 30, 40, 52, 64]]),
        "face-pull": StrengthTable(male: [[50, 7, 17, 31, 50, 72], [60, 10, 21, 37, 57, 80], [70, 13, 25, 42, 63, 88], [80, 15, 29, 47, 69, 95], [90, 18, 32, 51, 75, 101], [100, 21, 35, 55, 80, 107], [110, 23, 39, 59, 84, 112], [120, 25, 42, 63, 89, 117]], female: [[50, 9, 17, 28, 43, 60], [60, 10, 19, 32, 47, 65], [70, 12, 22, 35, 51, 69], [80, 14, 24, 38, 54, 73], [90, 15, 26, 40, 57, 77], [100, 17, 28, 43, 60, 80], [110, 18, 30, 45, 63, 83], [120, 20, 31, 47, 65, 86]]),
        "front-raise": StrengthTable(male: [[50, 2, 5, 11, 19, 28], [60, 2, 7, 13, 22, 32], [70, 3, 8, 15, 24, 35], [80, 4, 10, 17, 27, 38], [90, 5, 11, 19, 29, 41], [100, 6, 12, 21, 31, 44], [110, 7, 14, 22, 33, 46], [120, 8, 15, 24, 35, 48]], female: [[50, 2, 5, 8, 13, 18], [60, 3, 5, 9, 14, 19], [70, 3, 6, 10, 15, 20], [80, 3, 6, 11, 16, 21], [90, 4, 7, 11, 16, 22], [100, 4, 7, 12, 17, 23], [110, 4, 8, 12, 17, 24], [120, 5, 8, 13, 18, 24]]),
        "front-squat": StrengthTable(male: [[50, 30, 45, 64, 87, 112], [60, 40, 57, 79, 104, 130], [70, 50, 69, 92, 119, 147], [80, 59, 79, 104, 133, 163], [90, 68, 90, 116, 146, 177], [100, 76, 99, 127, 158, 190], [110, 84, 108, 137, 169, 203], [120, 91, 117, 147, 180, 215]], female: [[50, 26, 39, 54, 72, 91], [60, 31, 44, 60, 79, 99], [70, 35, 48, 65, 85, 106], [80, 38, 53, 70, 90, 112], [90, 41, 56, 75, 95, 118], [100, 44, 60, 79, 100, 123], [110, 47, 63, 82, 104, 127], [120, 50, 66, 86, 108, 132]]),
        "hack-squat": StrengthTable(male: [[50, 30, 58, 97, 146, 203], [60, 41, 73, 117, 171, 231], [70, 52, 88, 135, 193, 257], [80, 63, 102, 152, 213, 280], [90, 74, 115, 168, 232, 302], [100, 84, 127, 183, 249, 321], [110, 93, 139, 197, 265, 340], [120, 102, 150, 210, 281, 357]], female: [[50, 19, 43, 78, 124, 176], [60, 24, 50, 87, 135, 190], [70, 28, 56, 95, 145, 202], [80, 32, 62, 102, 154, 212], [90, 36, 67, 109, 162, 221], [100, 40, 72, 115, 169, 230], [110, 43, 76, 121, 176, 238], [120, 46, 80, 126, 182, 245]]),
        "hammer-curl": StrengthTable(male: [[50, 5, 9, 15, 22, 30], [60, 7, 12, 18, 26, 34], [70, 9, 14, 21, 29, 39], [80, 11, 16, 24, 33, 42], [90, 12, 19, 27, 36, 46], [100, 14, 21, 29, 39, 49], [110, 16, 23, 31, 41, 52], [120, 17, 25, 34, 44, 55]], female: [[50, 4, 7, 11, 15, 20], [60, 5, 8, 12, 17, 22], [70, 6, 9, 13, 18, 24], [80, 6, 10, 14, 19, 25], [90, 7, 10, 15, 20, 26], [100, 7, 11, 16, 22, 28], [110, 8, 12, 17, 22, 29], [120, 9, 12, 17, 23, 30]]),
        "hip-abduction": StrengthTable(male: [[50, 23, 42, 70, 104, 143], [60, 28, 50, 79, 115, 156], [70, 33, 57, 88, 126, 168], [80, 38, 63, 95, 135, 179], [90, 43, 69, 103, 143, 188], [100, 47, 74, 109, 151, 197], [110, 51, 79, 115, 158, 205], [120, 55, 84, 121, 165, 213]], female: [[50, 23, 41, 65, 93, 126], [60, 26, 45, 69, 99, 132], [70, 29, 48, 73, 103, 137], [80, 31, 50, 76, 107, 142], [90, 33, 53, 79, 111, 146], [100, 34, 55, 82, 114, 150], [110, 36, 57, 85, 117, 154], [120, 38, 59, 87, 120, 157]]),
        "hip-adduction": StrengthTable(male: [[50, 26, 48, 78, 116, 158], [60, 32, 55, 87, 126, 171], [70, 36, 62, 95, 136, 182], [80, 41, 67, 102, 145, 192], [90, 45, 73, 109, 152, 201], [100, 49, 78, 115, 159, 209], [110, 53, 82, 121, 166, 216], [120, 56, 87, 126, 172, 223]], female: [[50, 19, 36, 59, 87, 120], [60, 22, 40, 64, 94, 127], [70, 25, 43, 68, 99, 134], [80, 27, 47, 73, 104, 139], [90, 30, 50, 76, 108, 144], [100, 32, 52, 80, 112, 149], [110, 34, 55, 83, 116, 153], [120, 36, 57, 86, 119, 157]]),
        "hip-thrust": StrengthTable(male: [[50, 20, 46, 85, 135, 193], [60, 32, 63, 107, 163, 227], [70, 44, 80, 129, 189, 257], [80, 56, 96, 149, 213, 285], [90, 68, 111, 168, 236, 311], [100, 80, 126, 186, 257, 335], [110, 91, 140, 203, 277, 358], [120, 102, 154, 219, 295, 379]], female: [[50, 30, 56, 92, 137, 187], [60, 35, 63, 100, 147, 199], [70, 39, 69, 108, 155, 209], [80, 43, 74, 114, 163, 218], [90, 47, 78, 120, 170, 226], [100, 50, 83, 125, 177, 234], [110, 54, 87, 130, 182, 240], [120, 57, 91, 135, 188, 247]]),
        "incline-bench-press": StrengthTable(male: [[50, 22, 34, 49, 66, 86], [60, 32, 45, 62, 82, 103], [70, 41, 56, 75, 96, 119], [80, 50, 66, 87, 109, 134], [90, 58, 76, 98, 122, 147], [100, 66, 86, 108, 134, 160], [110, 74, 94, 118, 145, 172], [120, 82, 103, 128, 155, 184]], female: [[50, 11, 20, 33, 49, 67], [60, 14, 25, 39, 56, 76], [70, 18, 29, 45, 63, 84], [80, 21, 34, 50, 69, 91], [90, 24, 38, 55, 75, 97], [100, 28, 42, 59, 80, 104], [110, 30, 45, 64, 85, 109], [120, 33, 49, 68, 90, 114]]),
        "incline-dumbbell-bench-press": StrengthTable(male: [[50, 10, 16, 24, 32, 42], [60, 14, 21, 29, 39, 49], [70, 18, 25, 34, 45, 56], [80, 22, 29, 39, 50, 62], [90, 25, 33, 44, 55, 68], [100, 28, 37, 48, 60, 73], [110, 31, 41, 52, 65, 78], [120, 34, 44, 56, 69, 83]], female: [[50, 6, 10, 16, 23, 31], [60, 7, 12, 19, 26, 35], [70, 9, 14, 21, 29, 38], [80, 10, 16, 23, 31, 41], [90, 12, 18, 25, 34, 43], [100, 13, 19, 27, 36, 46], [110, 14, 20, 28, 38, 48], [120, 15, 22, 30, 40, 50]]),
        "incline-dumbbell-curl": StrengthTable(male: [[50, 5, 8, 13, 18, 24], [60, 7, 10, 15, 21, 27], [70, 8, 12, 18, 24, 30], [80, 10, 14, 20, 26, 33], [90, 11, 16, 22, 28, 36], [100, 12, 17, 23, 30, 38], [110, 14, 19, 25, 32, 40], [120, 15, 20, 27, 34, 42]], female: [[50, 4, 7, 10, 14, 18], [60, 5, 8, 11, 15, 19], [70, 6, 8, 12, 16, 20], [80, 6, 9, 13, 17, 22], [90, 7, 10, 14, 18, 23], [100, 7, 10, 14, 19, 24], [110, 8, 11, 15, 20, 25], [120, 8, 12, 16, 20, 25]]),
        "lat-pulldown": StrengthTable(male: [[50, 29, 43, 60, 79, 101], [60, 35, 50, 69, 90, 113], [70, 42, 57, 77, 99, 123], [80, 47, 64, 85, 108, 133], [90, 52, 70, 92, 116, 142], [100, 57, 76, 98, 123, 150], [110, 62, 81, 104, 130, 157], [120, 66, 86, 110, 136, 164]], female: [[50, 20, 30, 42, 56, 72], [60, 23, 33, 46, 60, 76], [70, 25, 36, 49, 64, 81], [80, 27, 38, 52, 68, 85], [90, 29, 41, 55, 71, 88], [100, 31, 43, 57, 74, 91], [110, 33, 45, 59, 76, 94], [120, 34, 47, 62, 79, 97]]),
        "leg-extension": StrengthTable(male: [[50, 29, 49, 75, 106, 142], [60, 36, 57, 85, 119, 156], [70, 42, 65, 95, 130, 169], [80, 48, 72, 103, 140, 180], [90, 53, 79, 111, 149, 191], [100, 58, 85, 119, 158, 201], [110, 63, 91, 126, 166, 209], [120, 68, 97, 132, 173, 218]], female: [[50, 19, 34, 55, 80, 109], [60, 22, 38, 59, 86, 115], [70, 24, 41, 64, 91, 121], [80, 27, 44, 67, 95, 126], [90, 29, 47, 71, 99, 131], [100, 31, 49, 74, 103, 135], [110, 33, 52, 76, 106, 138], [120, 34, 54, 79, 109, 142]]),
        "lying-leg-curl": StrengthTable(male: [[50, 15, 27, 43, 63, 85], [60, 21, 34, 52, 73, 96], [70, 25, 40, 59, 82, 107], [80, 30, 46, 66, 90, 116], [90, 35, 51, 73, 98, 125], [100, 39, 57, 79, 105, 133], [110, 43, 62, 85, 111, 140], [120, 47, 66, 90, 117, 147]], female: [[50, 13, 21, 32, 46, 62], [60, 15, 24, 36, 51, 67], [70, 17, 27, 40, 55, 71], [80, 19, 29, 43, 58, 75], [90, 21, 32, 45, 62, 79], [100, 23, 34, 48, 65, 83], [110, 24, 36, 50, 67, 86], [120, 26, 38, 53, 70, 89]]),
        "machine-row": StrengthTable(male: [[50, 23, 41, 66, 97, 131], [60, 31, 52, 80, 113, 151], [70, 39, 62, 92, 128, 168], [80, 47, 72, 104, 142, 184], [90, 54, 81, 115, 155, 198], [100, 62, 90, 125, 167, 211], [110, 68, 98, 135, 178, 224], [120, 75, 106, 144, 188, 236]], female: [[50, 18, 31, 47, 67, 90], [60, 21, 34, 51, 72, 96], [70, 23, 37, 55, 77, 101], [80, 25, 40, 58, 80, 105], [90, 27, 42, 61, 84, 109], [100, 29, 44, 64, 87, 113], [110, 30, 46, 66, 90, 116], [120, 32, 48, 69, 93, 119]]),
        "machine-shoulder-press": StrengthTable(male: [[50, 11, 25, 44, 70, 100], [60, 17, 33, 56, 84, 116], [70, 23, 42, 66, 97, 131], [80, 29, 50, 76, 109, 145], [90, 35, 57, 86, 120, 158], [100, 41, 64, 94, 130, 170], [110, 47, 71, 103, 140, 181], [120, 52, 78, 111, 149, 191]], female: [[50, 6, 14, 27, 43, 62], [60, 8, 17, 30, 47, 66], [70, 9, 19, 32, 50, 71], [80, 10, 21, 35, 53, 74], [90, 12, 22, 37, 56, 78], [100, 13, 24, 39, 59, 81], [110, 14, 26, 41, 61, 84], [120, 15, 27, 43, 63, 86]]),
        "preacher-curl": StrengthTable(male: [[50, 11, 19, 30, 43, 58], [60, 14, 23, 35, 50, 66], [70, 17, 27, 40, 56, 72], [80, 20, 31, 45, 61, 78], [90, 23, 35, 49, 66, 84], [100, 26, 38, 53, 70, 89], [110, 29, 41, 56, 74, 94], [120, 31, 44, 60, 78, 98]], female: [[50, 7, 12, 20, 30, 41], [60, 8, 15, 23, 34, 46], [70, 10, 17, 26, 37, 50], [80, 12, 19, 29, 41, 54], [90, 14, 21, 32, 44, 57], [100, 15, 23, 34, 46, 60], [110, 17, 25, 36, 49, 63], [120, 18, 27, 38, 51, 66]]),
        "reverse-fly": StrengthTable(male: [[50, 1, 4, 10, 20, 31], [60, 2, 6, 13, 23, 35], [70, 2, 7, 15, 26, 39], [80, 3, 9, 17, 29, 42], [90, 4, 10, 19, 31, 45], [100, 5, 12, 21, 34, 48], [110, 6, 13, 23, 36, 51], [120, 7, 14, 25, 38, 53]], female: [[50, 2, 5, 9, 14, 20], [60, 3, 5, 10, 15, 21], [70, 3, 6, 10, 16, 22], [80, 3, 6, 11, 17, 23], [90, 4, 7, 12, 17, 24], [100, 4, 7, 12, 18, 25], [110, 4, 8, 13, 18, 25], [120, 4, 8, 13, 19, 26]]),
        "romanian-deadlift": StrengthTable(male: [[50, 32, 51, 76, 106, 140], [60, 43, 65, 93, 127, 163], [70, 54, 79, 110, 145, 184], [80, 65, 92, 125, 163, 203], [90, 75, 104, 139, 179, 221], [100, 85, 115, 152, 194, 238], [110, 95, 126, 164, 208, 254], [120, 104, 137, 176, 221, 268]], female: [[50, 27, 42, 61, 84, 109], [60, 31, 47, 67, 90, 116], [70, 34, 51, 71, 96, 122], [80, 37, 54, 75, 100, 128], [90, 40, 57, 79, 105, 132], [100, 42, 60, 83, 109, 137], [110, 44, 63, 86, 112, 141], [120, 46, 65, 89, 116, 145]]),
        "seated-cable-row": StrengthTable(male: [[50, 26, 40, 57, 78, 101], [60, 33, 49, 68, 90, 115], [70, 40, 57, 78, 102, 128], [80, 47, 65, 87, 112, 140], [90, 53, 72, 96, 122, 150], [100, 59, 79, 104, 131, 160], [110, 65, 86, 111, 139, 170], [120, 70, 92, 118, 147, 178]], female: [[50, 18, 28, 41, 56, 73], [60, 21, 32, 45, 62, 79], [70, 24, 35, 50, 66, 85], [80, 26, 38, 53, 71, 89], [90, 29, 41, 57, 75, 94], [100, 31, 44, 60, 78, 98], [110, 33, 47, 63, 82, 102], [120, 35, 49, 66, 85, 105]]),
        "seated-calf-raise": StrengthTable(male: [[50, 14, 33, 61, 98, 141], [60, 20, 41, 73, 112, 158], [70, 26, 50, 83, 126, 174], [80, 31, 57, 93, 138, 188], [90, 37, 64, 102, 149, 201], [100, 42, 71, 111, 159, 213], [110, 47, 78, 119, 169, 224], [120, 51, 84, 126, 178, 235]], female: [[50, 11, 29, 56, 93, 137], [60, 14, 34, 63, 102, 147], [70, 17, 38, 69, 109, 156], [80, 20, 42, 74, 116, 164], [90, 22, 46, 79, 122, 171], [100, 25, 49, 84, 128, 178], [110, 27, 52, 88, 133, 184], [120, 29, 55, 92, 138, 190]]),
        "seated-dumbbell-shoulder-press": StrengthTable(male: [[50, 8, 13, 20, 28, 36], [60, 12, 17, 25, 34, 43], [70, 15, 21, 29, 39, 49], [80, 18, 25, 34, 44, 54], [90, 21, 28, 38, 48, 59], [100, 24, 32, 41, 52, 64], [110, 26, 35, 45, 56, 68], [120, 29, 38, 48, 60, 73]], female: [[50, 6, 10, 14, 19, 25], [60, 7, 11, 16, 22, 28], [70, 9, 13, 18, 24, 30], [80, 10, 14, 19, 26, 32], [90, 11, 15, 21, 27, 34], [100, 12, 16, 22, 29, 36], [110, 13, 17, 23, 30, 37], [120, 14, 19, 25, 32, 39]]),
        "seated-leg-curl": StrengthTable(male: [[50, 23, 38, 58, 83, 111], [60, 29, 45, 67, 94, 123], [70, 34, 52, 76, 103, 134], [80, 39, 58, 83, 112, 144], [90, 44, 64, 90, 120, 152], [100, 48, 69, 96, 127, 161], [110, 52, 74, 102, 134, 168], [120, 56, 79, 107, 140, 175]], female: [[50, 17, 28, 43, 62, 83], [60, 19, 31, 47, 67, 88], [70, 21, 34, 51, 70, 93], [80, 23, 36, 53, 74, 97], [90, 25, 39, 56, 77, 100], [100, 26, 41, 59, 80, 103], [110, 28, 42, 61, 83, 106], [120, 29, 44, 63, 85, 109]]),
        "shoulder-press": StrengthTable(male: [[50, 15, 24, 36, 51, 67], [60, 21, 32, 45, 62, 79], [70, 27, 39, 54, 72, 90], [80, 33, 46, 62, 81, 101], [90, 38, 53, 70, 90, 111], [100, 44, 59, 77, 98, 120], [110, 49, 65, 84, 105, 128], [120, 54, 71, 90, 113, 136]], female: [[50, 10, 17, 27, 38, 51], [60, 12, 20, 31, 43, 57], [70, 15, 23, 34, 47, 62], [80, 17, 26, 37, 51, 66], [90, 19, 28, 40, 54, 70], [100, 21, 31, 43, 58, 74], [110, 23, 33, 46, 61, 77], [120, 24, 35, 48, 64, 80]]),
        "skullcrusher": StrengthTable(male: [[50, 8, 15, 25, 37, 50], [60, 12, 20, 31, 45, 60], [70, 16, 25, 38, 52, 68], [80, 20, 30, 43, 59, 76], [90, 24, 35, 49, 65, 83], [100, 27, 39, 54, 71, 90], [110, 31, 44, 59, 77, 96], [120, 35, 48, 64, 83, 103]], female: [[50, 6, 11, 18, 27, 37], [60, 7, 12, 20, 29, 40], [70, 8, 14, 22, 32, 43], [80, 9, 15, 24, 34, 45], [90, 10, 17, 25, 36, 48], [100, 11, 18, 27, 38, 50], [110, 12, 19, 28, 39, 52], [120, 13, 20, 30, 41, 53]]),
        "sled-leg-press": StrengthTable(male: [[50, 51, 89, 141, 204, 275], [60, 71, 115, 173, 242, 319], [70, 90, 139, 202, 277, 359], [80, 109, 162, 230, 309, 395], [90, 127, 184, 255, 338, 429], [100, 144, 205, 280, 366, 460], [110, 160, 224, 302, 392, 489], [120, 176, 243, 324, 417, 516]], female: [[50, 39, 73, 122, 183, 252], [60, 49, 87, 140, 204, 277], [70, 58, 100, 155, 223, 299], [80, 67, 111, 170, 240, 319], [90, 76, 122, 183, 256, 337], [100, 83, 132, 195, 270, 353], [110, 91, 142, 206, 284, 369], [120, 98, 150, 217, 296, 383]]),
        "smith-machine-bench-press": StrengthTable(male: [[50, 27, 41, 59, 79, 102], [60, 36, 52, 72, 94, 119], [70, 45, 62, 84, 108, 134], [80, 53, 72, 95, 120, 148], [90, 61, 81, 105, 132, 161], [100, 68, 89, 115, 143, 173], [110, 75, 98, 124, 153, 184], [120, 82, 105, 132, 163, 194]], female: [[50, 13, 23, 37, 55, 75], [60, 16, 28, 43, 62, 83], [70, 20, 32, 49, 69, 91], [80, 23, 36, 54, 75, 98], [90, 26, 40, 58, 80, 104], [100, 29, 43, 62, 85, 109], [110, 31, 47, 66, 89, 115], [120, 34, 50, 70, 94, 119]]),
        "smith-machine-squat": StrengthTable(male: [[50, 27, 47, 73, 105, 141], [60, 37, 60, 89, 124, 163], [70, 47, 72, 104, 142, 183], [80, 57, 84, 118, 158, 202], [90, 66, 95, 131, 173, 219], [100, 75, 106, 144, 187, 234], [110, 83, 116, 155, 200, 249], [120, 91, 125, 166, 213, 263]], female: [[50, 18, 34, 55, 81, 111], [60, 22, 38, 61, 88, 119], [70, 25, 42, 66, 94, 126], [80, 28, 46, 70, 99, 132], [90, 30, 49, 74, 104, 138], [100, 33, 52, 78, 109, 143], [110, 35, 55, 82, 113, 148], [120, 37, 58, 85, 117, 152]]),
        "squat": StrengthTable(male: [[50, 36, 55, 78, 106, 137], [60, 49, 71, 98, 129, 162], [70, 62, 86, 116, 149, 185], [80, 75, 101, 132, 168, 206], [90, 87, 115, 148, 186, 226], [100, 98, 128, 163, 203, 244], [110, 109, 140, 177, 218, 261], [120, 120, 152, 191, 233, 278]], female: [[50, 26, 42, 63, 88, 116], [60, 32, 49, 72, 99, 129], [70, 37, 56, 80, 109, 140], [80, 42, 62, 88, 117, 149], [90, 47, 68, 94, 125, 158], [100, 52, 74, 101, 132, 166], [110, 56, 79, 107, 139, 174], [120, 60, 83, 112, 145, 181]]),
        "stiff-legged-deadlift": StrengthTable(male: [[50, 33, 54, 82, 115, 151], [60, 45, 68, 99, 135, 175], [70, 55, 82, 115, 153, 196], [80, 66, 94, 130, 170, 215], [90, 76, 106, 143, 186, 232], [100, 85, 117, 156, 201, 248], [110, 94, 128, 168, 214, 264], [120, 103, 138, 180, 227, 278]], female: [[50, 24, 39, 59, 84, 111], [60, 29, 45, 67, 93, 121], [70, 33, 51, 74, 100, 130], [80, 37, 56, 80, 108, 138], [90, 41, 61, 85, 114, 145], [100, 45, 65, 91, 120, 152], [110, 48, 69, 95, 126, 158], [120, 51, 73, 100, 131, 164]]),
        "t-bar-row": StrengthTable(male: [[50, 16, 30, 48, 71, 97], [60, 24, 39, 60, 85, 114], [70, 31, 49, 72, 99, 129], [80, 38, 58, 82, 111, 143], [90, 45, 66, 92, 123, 156], [100, 52, 74, 102, 134, 169], [110, 58, 82, 111, 144, 180], [120, 64, 89, 119, 154, 191]], female: [[50, 12, 23, 37, 56, 77], [60, 15, 26, 42, 62, 84], [70, 17, 30, 46, 67, 89], [80, 19, 33, 50, 71, 95], [90, 22, 35, 53, 75, 99], [100, 24, 38, 57, 79, 104], [110, 26, 40, 59, 82, 107], [120, 27, 43, 62, 85, 111]]),
        "tricep-pushdown": StrengthTable(male: [[50, 10, 21, 36, 55, 78], [60, 14, 26, 43, 64, 89], [70, 18, 31, 50, 73, 98], [80, 22, 36, 56, 80, 107], [90, 25, 41, 62, 87, 115], [100, 29, 46, 67, 93, 122], [110, 32, 50, 72, 99, 129], [120, 35, 54, 77, 105, 135]], female: [[50, 7, 14, 24, 38, 53], [60, 9, 17, 28, 42, 59], [70, 11, 19, 31, 46, 63], [80, 12, 22, 34, 50, 67], [90, 14, 24, 37, 53, 71], [100, 16, 26, 40, 56, 75], [110, 17, 28, 42, 59, 78], [120, 19, 30, 44, 62, 81]]),
        "tricep-rope-pushdown": StrengthTable(male: [[50, 8, 17, 29, 46, 65], [60, 11, 21, 35, 53, 74], [70, 14, 26, 41, 60, 82], [80, 17, 30, 46, 66, 89], [90, 20, 34, 51, 72, 96], [100, 23, 37, 56, 78, 102], [110, 26, 41, 60, 83, 108], [120, 29, 44, 64, 87, 113]], female: [[50, 6, 12, 21, 32, 45], [60, 8, 15, 24, 35, 49], [70, 9, 17, 26, 38, 52], [80, 11, 18, 29, 41, 55], [90, 12, 20, 31, 44, 58], [100, 13, 22, 33, 46, 61], [110, 14, 23, 34, 48, 63], [120, 15, 24, 36, 50, 65]]),
        "upright-row": StrengthTable(male: [[50, 10, 21, 37, 56, 79], [60, 15, 27, 45, 66, 91], [70, 19, 33, 52, 75, 102], [80, 23, 39, 59, 84, 111], [90, 27, 44, 65, 91, 120], [100, 31, 49, 71, 98, 128], [110, 35, 53, 77, 105, 135], [120, 39, 58, 82, 111, 143]], female: [[50, 9, 16, 26, 38, 52], [60, 11, 19, 30, 42, 57], [70, 13, 21, 32, 46, 61], [80, 15, 24, 35, 49, 64], [90, 16, 26, 38, 52, 68], [100, 18, 28, 40, 55, 71], [110, 19, 29, 42, 57, 73], [120, 21, 31, 44, 59, 76]]),
        "walking-lunge": StrengthTable(male: [[50, 4, 14, 32, 56, 86], [60, 7, 20, 40, 67, 98], [70, 11, 25, 47, 76, 110], [80, 14, 31, 54, 85, 120], [90, 18, 35, 61, 93, 130], [100, 21, 40, 67, 101, 139], [110, 24, 45, 73, 108, 147], [120, 28, 49, 78, 114, 155]], female: [[50, 9, 18, 32, 49, 70], [60, 10, 19, 33, 51, 71], [70, 10, 20, 34, 52, 73], [80, 11, 21, 35, 53, 74], [90, 11, 21, 36, 54, 75], [100, 11, 22, 37, 55, 76], [110, 12, 22, 37, 56, 77], [120, 12, 23, 38, 56, 78]]),
    ]

    // MARK: - Exercise Mappings (129 / 129 catalog IDs)

    private static let exerciseMappings: [String: StandardMapping] = [
        "larsen-press": StandardMapping(tableKey: "bench-press", multiplier: 0.90, isEstimated: true, sourceNote: "Est. biomécanique · sans leg drive (≈0,90× couché barre)"),
        "incline-smith-machine-press": StandardMapping(tableKey: "incline-bench-press", multiplier: 0.98, isEstimated: true, sourceNote: "Est. biomécanique · Smith guidé incliné (≈0,98× incliné barre)"),
        "pec-deck-seated-cable-fly": StandardMapping(tableKey: "cable-fly", multiplier: 1.15, isEstimated: true, sourceNote: "Est. biomécanique · machine stable (≈1,15× écarté poulie)"),
        "guillotine-press": StandardMapping(tableKey: "bench-press", multiplier: 0.85, isEstimated: true, sourceNote: "Est. biomécanique · prise large cou (≈0,85× couché barre)"),
        "weighted-dips": StandardMapping(tableKey: "bench-press", multiplier: 0.50, isEstimated: true, sourceNote: "Est. biomécanique · charge lestée ajoutée (≈0,50× couché barre)"),
        "developpe-couche-barre": StandardMapping(tableKey: "bench-press", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "developpe-incline-barre": StandardMapping(tableKey: "incline-bench-press", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "developpe-decline-barre": StandardMapping(tableKey: "decline-bench-press", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "developpe-couche-halteres": StandardMapping(tableKey: "dumbbell-bench-press", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "developpe-incline-halteres": StandardMapping(tableKey: "incline-dumbbell-bench-press", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "ecarte-incline-halteres": StandardMapping(tableKey: "cable-fly", multiplier: 0.65, isEstimated: true, sourceNote: "Est. biomécanique · haltère unilatéral incliné (≈0,65× fly poulie)"),
        "ecarte-couche-halteres": StandardMapping(tableKey: "cable-fly", multiplier: 0.72, isEstimated: true, sourceNote: "Est. biomécanique · haltère unilatéral (≈0,72× fly poulie)"),
        "cable-fly-poulie-haute": StandardMapping(tableKey: "cable-fly", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "cable-fly-poulie-basse": StandardMapping(tableKey: "cable-fly", multiplier: 0.90, isEstimated: true, sourceNote: "Est. biomécanique · trajectoire ascendante (≈0,90× fly poulie)"),
        "chest-press-convergente": StandardMapping(tableKey: "smith-machine-bench-press", multiplier: 1.05, isEstimated: true, sourceNote: "Est. biomécanique · machine convergente (≈1,05× Smith bench)"),
        "incline-chest-press-machine": StandardMapping(tableKey: "incline-bench-press", multiplier: 1.02, isEstimated: true, sourceNote: "Est. biomécanique · machine guidée (≈1,02× incliné barre)"),
        "pompes-classiques": StandardMapping(tableKey: "bench-press", multiplier: 0.65, isEstimated: true, sourceNote: "Est. biomécanique · charge effective (≈0,65× couché barre)"),
        "pompes-deficit": StandardMapping(tableKey: "bench-press", multiplier: 0.60, isEstimated: true, sourceNote: "Est. biomécanique · amplitude étendue (≈0,60× couché barre)"),
        "pullover-haltere": StandardMapping(tableKey: "dumbbell-tricep-extension", multiplier: 1.25, isEstimated: true, sourceNote: "Est. biomécanique · levier grand dorsal/pec (≈1,25× ext. haltère)"),
        "sagittal-plane-row": StandardMapping(tableKey: "seated-cable-row", multiplier: 0.90, isEstimated: true, sourceNote: "Est. biomécanique · coudes serrés grand dorsal (≈0,90× tirage hor.)"),
        "iliac-lat-pulldown": StandardMapping(tableKey: "lat-pulldown", multiplier: 0.52, isEstimated: true, sourceNote: "Est. biomécanique · unilatéral poulie haute (≈0,52× tirage vert.)"),
        "kelso-shrugs": StandardMapping(tableKey: "machine-row", multiplier: 0.95, isEstimated: true, sourceNote: "Est. biomécanique · machine buste appuyé, sans flexion coude (≈0,95× rowing mach.)"),
        "chest-supported-t-bar-row": StandardMapping(tableKey: "t-bar-row", multiplier: 0.95, isEstimated: true, sourceNote: "Est. biomécanique · buste appuyé sans élan (≈0,95× T-bar row)"),
        "upper-back-row": StandardMapping(tableKey: "seated-cable-row", multiplier: 0.88, isEstimated: true, sourceNote: "Est. biomécanique · coudes ouverts haut du dos (≈0,88× tirage hor.)"),
        "meadows-row": StandardMapping(tableKey: "dumbbell-row", multiplier: 0.95, isEstimated: true, sourceNote: "Est. biomécanique · landmine unilatéral pronation (≈0,95× rowing halt.)"),
        "traction-lestee": StandardMapping(tableKey: "lat-pulldown", multiplier: 0.55, isEstimated: true, sourceNote: "Est. biomécanique · charge lestée ajoutée (≈0,55× tirage vert.)"),
        "traction-supination": StandardMapping(tableKey: "lat-pulldown", multiplier: 0.58, isEstimated: true, sourceNote: "Est. biomécanique · charge lestée supination (≈0,58× tirage vert.)"),
        "traction-assistee-machine": StandardMapping(tableKey: "lat-pulldown", multiplier: 0.90, isEstimated: true, sourceNote: "Est. biomécanique · résistance équivalente (≈0,90× tirage vert.)"),
        "rowing-barre": StandardMapping(tableKey: "bent-over-row", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "pendlay-row": StandardMapping(tableKey: "bent-over-row", multiplier: 0.92, isEstimated: true, sourceNote: "Est. biomécanique · départ mort strict (≈0,92× rowing barre)"),
        "deadlift-conventionnel": StandardMapping(tableKey: "deadlift", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "rack-pull": StandardMapping(tableKey: "deadlift", multiplier: 1.22, isEstimated: true, sourceNote: "Est. biomécanique · amplitude partielle haute (≈1,22× soulevé de terre)"),
        "rowing-haltere-unilateral": StandardMapping(tableKey: "dumbbell-row", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "rowing-incline-halteres": StandardMapping(tableKey: "chest-supported-dumbbell-row", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "tirage-vertical-large": StandardMapping(tableKey: "lat-pulldown", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "tirage-vertical-neutre": StandardMapping(tableKey: "lat-pulldown", multiplier: 1.05, isEstimated: true, sourceNote: "Est. biomécanique · prise neutre plus forte (≈1,05× tirage large)"),
        "tirage-horizontal-poulie": StandardMapping(tableKey: "seated-cable-row", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "straight-arm-pulldown": StandardMapping(tableKey: "lat-pulldown", multiplier: 0.50, isEstimated: true, sourceNote: "Est. biomécanique · bras tendus levier long (≈0,50× tirage vert.)"),
        "machine-high-row": StandardMapping(tableKey: "machine-row", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "shrugs-barre": StandardMapping(tableKey: "barbell-shrug", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "top-half-seated-dumbbell-shoulder-press": StandardMapping(tableKey: "seated-dumbbell-shoulder-press", multiplier: 1.12, isEstimated: true, sourceNote: "Est. biomécanique · amplitude partielle haute (≈1,12× SD shoulder press)"),
        "cuffed-lateral-raise": StandardMapping(tableKey: "cable-lateral-raise", multiplier: 0.95, isEstimated: true, sourceNote: "Est. biomécanique · manchette poignet, sans limite grip (≈0,95× élév. lat. poulie)"),
        "cuffed-egyptian-lateral-raise": StandardMapping(tableKey: "cable-lateral-raise", multiplier: 0.90, isEstimated: true, sourceNote: "Est. biomécanique · penché + manchette poignet (≈0,90× élév. lat. poulie)"),
        "cuffed-y-raise": StandardMapping(tableKey: "cable-lateral-raise", multiplier: 0.78, isEstimated: true, sourceNote: "Est. biomécanique · plan Y + manchette poignet (≈0,78× élév. lat. poulie)"),
        "cuffed-rear-delt-fly": StandardMapping(tableKey: "reverse-fly", multiplier: 0.92, isEstimated: true, sourceNote: "Est. biomécanique · poulie + manchette poignet (≈0,92× reverse fly)"),
        "cuffed-front-raise": StandardMapping(tableKey: "front-raise", multiplier: 0.95, isEstimated: true, sourceNote: "Est. biomécanique · poulie + manchette poignet (≈0,95× élév. frontale)"),
        "egyptian-lateral-raise": StandardMapping(tableKey: "cable-lateral-raise", multiplier: 0.95, isEstimated: true, sourceNote: "Est. biomécanique · incliné tension étirée (≈0,95× élév. lat. poulie)"),
        "y-raises-poulie": StandardMapping(tableKey: "cable-lateral-raise", multiplier: 0.80, isEstimated: true, sourceNote: "Est. biomécanique · trajectoire en Y (≈0,80× élév. lat. poulie)"),
        "reverse-pec-deck": StandardMapping(tableKey: "reverse-fly", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "seated-dumbbell-overhead-press": StandardMapping(tableKey: "seated-dumbbell-shoulder-press", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "lu-raises": StandardMapping(tableKey: "dumbbell-lateral-raise", multiplier: 0.65, isEstimated: true, sourceNote: "Est. biomécanique · amplitude complète 180° (≈0,65× élév. lat. halt.)"),
        "developpe-militaire-barre": StandardMapping(tableKey: "shoulder-press", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "developpe-militaire-smith": StandardMapping(tableKey: "machine-shoulder-press", multiplier: 0.95, isEstimated: true, sourceNote: "Est. biomécanique · Smith guidé (≈0,95× shoulder press mach.)"),
        "developpe-arnold": StandardMapping(tableKey: "seated-dumbbell-shoulder-press", multiplier: 0.88, isEstimated: true, sourceNote: "Est. biomécanique · rotation + amplitude étendue (≈0,88× SD press)"),
        "elevations-laterales-halteres": StandardMapping(tableKey: "dumbbell-lateral-raise", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "elevations-laterales-poulie-hauteur": StandardMapping(tableKey: "cable-lateral-raise", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "elevations-laterales-machine": StandardMapping(tableKey: "dumbbell-lateral-raise", multiplier: 1.35, isEstimated: true, sourceNote: "Est. biomécanique · levier machine guidé (≈1,35× élév. lat. halt.)"),
        "elevations-frontales-halteres": StandardMapping(tableKey: "front-raise", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "face-pull-corde": StandardMapping(tableKey: "face-pull", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "oiseau-buste-penche-halteres": StandardMapping(tableKey: "reverse-fly", multiplier: 0.92, isEstimated: true, sourceNote: "Est. biomécanique · haltères instables (≈0,92× reverse fly)"),
        "tirage-menton-poulie": StandardMapping(tableKey: "upright-row", multiplier: 0.95, isEstimated: true, sourceNote: "Est. biomécanique · corde poulie (≈0,95× upright row)"),
        "shoulder-press-machine": StandardMapping(tableKey: "machine-shoulder-press", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "pike-push-up": StandardMapping(tableKey: "shoulder-press", multiplier: 0.68, isEstimated: true, sourceNote: "Est. biomécanique · poids du corps incliné (≈0,68× OHP barre)"),
        "recline-dumbbell-curl": StandardMapping(tableKey: "incline-dumbbell-curl", multiplier: 0.88, isEstimated: true, sourceNote: "Est. biomécanique · biceps très étiré sur banc incliné (≈0,88× curl incliné)"),
        "cuffed-bayesian-cable-curl": StandardMapping(tableKey: "incline-dumbbell-curl", multiplier: 0.92, isEstimated: true, sourceNote: "Est. biomécanique · manchette poignet, sans limite grip (≈0,92× curl incliné)"),
        "cuffed-triceps-extension": StandardMapping(tableKey: "tricep-pushdown", multiplier: 0.88, isEstimated: true, sourceNote: "Est. biomécanique · unilatéral manchette poignet (≈0,88× pushdown)"),
        "cuffed-overhead-triceps-extension": StandardMapping(tableKey: "cable-overhead-tricep-extension", multiplier: 0.90, isEstimated: true, sourceNote: "Est. biomécanique · overhead manchette poignet (≈0,90× ext. overhead)"),
        "cuffed-cross-body-extension": StandardMapping(tableKey: "tricep-pushdown", multiplier: 0.50, isEstimated: true, sourceNote: "Est. biomécanique · unilatéral croisé + manchette (≈0,50× pushdown)"),
        "jm-press-barre": StandardMapping(tableKey: "skullcrusher", multiplier: 1.25, isEstimated: true, sourceNote: "Est. biomécanique · hybride serré/barre au front (≈1,25× skullcrusher)"),
        "jm-press-smith-machine": StandardMapping(tableKey: "skullcrusher", multiplier: 1.22, isEstimated: true, sourceNote: "Est. biomécanique · Smith guidé hybride (≈1,22× skullcrusher)"),
        "jm-press-halteres": StandardMapping(tableKey: "skullcrusher", multiplier: 0.55, isEstimated: true, sourceNote: "Est. biomécanique · haltère unilatéral hybride (≈0,55× skullcrusher)"),
        "bayesian-cable-curl": StandardMapping(tableKey: "incline-dumbbell-curl", multiplier: 0.90, isEstimated: true, sourceNote: "Est. biomécanique · épaule en extension unilatéral (≈0,90× curl incliné)"),
        "katana-triceps-extension": StandardMapping(tableKey: "cable-overhead-tricep-extension", multiplier: 0.82, isEstimated: true, sourceNote: "Est. biomécanique · câbles croisés overhead (≈0,82× ext. overhead)"),
        "preacher-curl-unilateral": StandardMapping(tableKey: "preacher-curl", multiplier: 0.48, isEstimated: true, sourceNote: "Est. biomécanique · bras unique strict (≈0,48× preacher curl barre)"),
        "overhead-cable-triceps-extension": StandardMapping(tableKey: "cable-overhead-tricep-extension", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "cross-body-cable-extension": StandardMapping(tableKey: "tricep-pushdown", multiplier: 0.48, isEstimated: true, sourceNote: "Est. biomécanique · unilatéral croisé strict (≈0,48× pushdown)"),
        "curl-barre-ez": StandardMapping(tableKey: "ez-bar-curl", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "curl-barre-droite": StandardMapping(tableKey: "barbell-curl", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "curl-halteres-alterne": StandardMapping(tableKey: "dumbbell-curl", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "curl-incline-halteres": StandardMapping(tableKey: "incline-dumbbell-curl", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "curl-marteau-halteres": StandardMapping(tableKey: "hammer-curl", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "curl-pupitre-machine": StandardMapping(tableKey: "preacher-curl", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "curl-poulie-basse": StandardMapping(tableKey: "cable-curl", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "curl-araignee-halteres": StandardMapping(tableKey: "incline-dumbbell-curl", multiplier: 0.95, isEstimated: true, sourceNote: "Est. biomécanique · pic de contraction strict (≈0,95× curl incliné)"),
        "skullcrusher-barre-ez": StandardMapping(tableKey: "skullcrusher", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "developpe-couche-prise-serree": StandardMapping(tableKey: "close-grip-bench-press", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "triceps-pushdown-corde": StandardMapping(tableKey: "tricep-rope-pushdown", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "triceps-pushdown-barre": StandardMapping(tableKey: "tricep-pushdown", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "dips-triceps": StandardMapping(tableKey: "close-grip-bench-press", multiplier: 0.50, isEstimated: true, sourceNote: "Est. biomécanique · charge lestée ajoutée (≈0,50× couché serré)"),
        "dips-banc": StandardMapping(tableKey: "close-grip-bench-press", multiplier: 0.42, isEstimated: true, sourceNote: "Est. biomécanique · amplitude réduite banc (≈0,42× couché serré)"),
        "wrist-curl-barre": StandardMapping(tableKey: "barbell-curl", multiplier: 0.75, isEstimated: true, sourceNote: "Est. biomécanique · flexion poignet (≈0,75× curl barre)"),
        "cuffed-cable-kickback": StandardMapping(tableKey: "hip-thrust", multiplier: 0.28, isEstimated: true, sourceNote: "Est. biomécanique · unilatéral poulie + manchette (≈0,28× hip thrust)"),
        "cuffed-cable-hip-abduction": StandardMapping(tableKey: "hip-abduction", multiplier: 0.30, isEstimated: true, sourceNote: "Est. biomécanique · unilatéral poulie + manchette (≈0,30× abd. machine)"),
        "pendulum-squat": StandardMapping(tableKey: "hack-squat", multiplier: 0.78, isEstimated: true, sourceNote: "Est. biomécanique · bras de levier pendulaire (≈0,78× hack squat)"),
        "hack-squat": StandardMapping(tableKey: "hack-squat", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "belt-squat": StandardMapping(tableKey: "squat", multiplier: 1.08, isEstimated: true, sourceNote: "Est. biomécanique · sans compression rachis (≈1,08× squat barre)"),
        "sissy-squat": StandardMapping(tableKey: "leg-extension", multiplier: 0.45, isEstimated: true, sourceNote: "Est. biomécanique · charge ajoutée/étirement quad (≈0,45× leg ext.)"),
        "bulgarian-split-squat": StandardMapping(tableKey: "bulgarian-split-squat", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "seated-leg-curl": StandardMapping(tableKey: "seated-leg-curl", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "nordic-hamstring-curl": StandardMapping(tableKey: "lying-leg-curl", multiplier: 0.85, isEstimated: true, sourceNote: "Est. biomécanique · levier corps entier ischios (≈0,85× leg curl allongé)"),
        "hip-thrust-machine": StandardMapping(tableKey: "hip-thrust", multiplier: 1.05, isEstimated: true, sourceNote: "Est. biomécanique · guidé machine stable (≈1,05× hip thrust barre)"),
        "deficit-romanian-deadlift": StandardMapping(tableKey: "romanian-deadlift", multiplier: 0.90, isEstimated: true, sourceNote: "Est. biomécanique · déficit + amplitude étirée (≈0,90× RDL barre)"),
        "squat-barre-high-bar": StandardMapping(tableKey: "squat", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "front-squat-barre": StandardMapping(tableKey: "front-squat", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "romanian-deadlift-barre": StandardMapping(tableKey: "romanian-deadlift", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "hip-thrust-barre": StandardMapping(tableKey: "hip-thrust", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "leg-press-45": StandardMapping(tableKey: "sled-leg-press", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "leg-extension": StandardMapping(tableKey: "leg-extension", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "lying-leg-curl": StandardMapping(tableKey: "lying-leg-curl", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "adductor-machine": StandardMapping(tableKey: "hip-adduction", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "abductor-machine": StandardMapping(tableKey: "hip-abduction", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "fentes-marchees-halteres": StandardMapping(tableKey: "walking-lunge", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "goblet-squat": StandardMapping(tableKey: "front-squat", multiplier: 0.48, isEstimated: true, sourceNote: "Est. biomécanique · haltère frontal unique (≈0,48× front squat)"),
        "rdl-halteres": StandardMapping(tableKey: "dumbbell-romanian-deadlift", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "mollets-debout-machine": StandardMapping(tableKey: "dumbbell-calf-raise", multiplier: 1.45, isEstimated: true, sourceNote: "Est. biomécanique · machine bilatérale (≈1,45× mollets halt.)"),
        "mollets-assis-machine": StandardMapping(tableKey: "seated-calf-raise", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "crunch-poulie-haute": StandardMapping(tableKey: "cable-crunch", multiplier: 1.00, isEstimated: false, sourceNote: "Strength Level"),
        "hanging-leg-raise": StandardMapping(tableKey: "cable-crunch", multiplier: 0.55, isEstimated: true, sourceNote: "Est. biomécanique · charge lestée suspendue (≈0,55× crunch poulie)"),
        "ab-wheel-rollout": StandardMapping(tableKey: "cable-crunch", multiplier: 0.65, isEstimated: true, sourceNote: "Est. biomécanique · levier anti-extension (≈0,65× crunch poulie)"),
        "crunch-machine": StandardMapping(tableKey: "cable-crunch", multiplier: 1.10, isEstimated: true, sourceNote: "Est. biomécanique · came guidée stable (≈1,10× crunch poulie)"),
        "gainage-planche": StandardMapping(tableKey: "cable-crunch", multiplier: 0.45, isEstimated: true, sourceNote: "Est. biomécanique · charge isométrique (≈0,45× crunch poulie)"),
        "gainage-lateral": StandardMapping(tableKey: "cable-crunch", multiplier: 0.35, isEstimated: true, sourceNote: "Est. biomécanique · obliques isométrique (≈0,35× crunch poulie)"),
        "woodchopper-poulie": StandardMapping(tableKey: "cable-crunch", multiplier: 0.62, isEstimated: true, sourceNote: "Est. biomécanique · rotation unilatérale (≈0,62× crunch poulie)"),
        "pallof-press-poulie": StandardMapping(tableKey: "cable-crunch", multiplier: 0.42, isEstimated: true, sourceNote: "Est. biomécanique · anti-rotation bras tendus (≈0,42× crunch poulie)"),
        "dead-bug": StandardMapping(tableKey: "cable-crunch", multiplier: 0.30, isEstimated: true, sourceNote: "Est. biomécanique · charge légère contrôle (≈0,30× crunch poulie)"),
        "dragon-flag": StandardMapping(tableKey: "cable-crunch", multiplier: 0.85, isEstimated: true, sourceNote: "Est. biomécanique · levier long avancé (≈0,85× crunch poulie)"),
        "crunch-decline-leste": StandardMapping(tableKey: "cable-crunch", multiplier: 0.55, isEstimated: true, sourceNote: "Est. biomécanique · disque poitrine (≈0,55× crunch poulie)"),
        "toes-to-bar": StandardMapping(tableKey: "cable-crunch", multiplier: 0.60, isEstimated: true, sourceNote: "Est. biomécanique · flexion complète suspendue (≈0,60× crunch poulie)"),
        "russian-twist-haltere": StandardMapping(tableKey: "cable-crunch", multiplier: 0.45, isEstimated: true, sourceNote: "Est. biomécanique · rotation lestée (≈0,45× crunch poulie)"),
    ]
}
