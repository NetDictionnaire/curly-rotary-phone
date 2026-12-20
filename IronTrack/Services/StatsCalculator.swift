import Foundation

enum StatsCalculator {
    struct ExerciseHistoryPoint: Identifiable {
        let id: UUID
        let date: Date
        let sessionName: String
        let maxWeight: Double
        let estimated1RM: Double
        let totalVolume: Double
        let bestSetWeight: Double
        let bestSetReps: Int
        let bestSetScore: Double
        let sets: [WorkoutSet]
    }

    struct MuscleWeeklyVolume: Identifiable {
        let id: MuscleGroup
        let muscle: MuscleGroup
        let volume: Double
        let sets: Int
    }

    struct PersonalRecord: Identifiable {
        let id: UUID
        let exerciseId: String
        let exerciseName: String
        let weight: Double
        let reps: Int
        let estimated1RM: Double
        let date: Date
    }

    static func estimated1RM(weight: Double, reps: Int, formula: OneRMFormula = .epley) -> Double {
        guard weight > 0, reps > 0 else { return 0 }
        if reps == 1 { return weight }
        switch formula {
        case .epley:
            return weight * (1.0 + Double(reps) / 30.0)
        case .brzycki:
            let denominator = Double(37 - min(reps, 36))
            return weight * (36.0 / denominator)
        }
    }

    static func previousPerformance(
        for exerciseId: String,
        excludingSessionId: UUID? = nil,
        in sessions: [WorkoutSession]
    ) -> [WorkoutSet] {
        let candidateSessions = sessions
            .filter { $0.isCompleted && $0.id != excludingSessionId }
            .sorted { ($0.endedAt ?? $0.startedAt) > ($1.endedAt ?? $1.startedAt) }

        for session in candidateSessions {
            guard let matchingExercise = session.sortedExercises.first(where: { $0.exerciseId == exerciseId }) else {
                continue
            }
            let completedSets = matchingExercise.sortedSets.filter(\.isCompleted)
            if !completedSets.isEmpty {
                return completedSets
            }
        }
        return []
    }

    static func previousSummaryText(
        for exerciseId: String,
        setOrder: Int,
        excludingSessionId: UUID? = nil,
        in sessions: [WorkoutSession]
    ) -> String? {
        let previousSets = previousPerformance(
            for: exerciseId,
            excludingSessionId: excludingSessionId,
            in: sessions
        )
        guard let matched = previousSets.first(where: { $0.order == setOrder }),
              matched.weight > 0 || matched.reps > 0 else {
            return nil
        }
        return "\(formatWeight(matched.weight)) kg x \(matched.reps)"
    }

    static func exerciseHistory(
        for exerciseId: String,
        formula: OneRMFormula = .epley,
        in sessions: [WorkoutSession]
    ) -> [ExerciseHistoryPoint] {
        let completedSessions = sessions
            .filter(\.isCompleted)
            .sorted { ($0.endedAt ?? $0.startedAt) < ($1.endedAt ?? $1.startedAt) }

        var points: [ExerciseHistoryPoint] = []
        points.reserveCapacity(completedSessions.count)

        for session in completedSessions {
            let matchingSets = session.sortedExercises
                .filter { $0.exerciseId == exerciseId }
                .flatMap(\.sortedSets)
                .filter(\.isCompleted)

            guard !matchingSets.isEmpty else { continue }

            let workingSets = matchingSets.filter { $0.setType != .warmup }
            let relevantSets = workingSets.isEmpty ? matchingSets : workingSets

            let maxWeight = relevantSets.map(\.weight).max() ?? 0
            let totalVolume = relevantSets.reduce(0.0) { $0 + $1.volume }

            var bestSet = relevantSets[0]
            var bestScore = estimated1RM(weight: bestSet.weight, reps: bestSet.reps, formula: formula)

            for set in relevantSets.dropFirst() {
                let score = estimated1RM(weight: set.weight, reps: set.reps, formula: formula)
                if score > bestScore ||
                    (score == bestScore && set.weight > bestSet.weight) ||
                    (score == bestScore && set.weight == bestSet.weight && set.reps > bestSet.reps) {
                    bestSet = set
                    bestScore = score
                }
            }

            points.append(
                ExerciseHistoryPoint(
                    id: session.id,
                    date: session.endedAt ?? session.startedAt,
                    sessionName: session.name,
                    maxWeight: maxWeight,
                    estimated1RM: bestScore,
                    totalVolume: totalVolume,
                    bestSetWeight: bestSet.weight,
                    bestSetReps: bestSet.reps,
                    bestSetScore: bestScore,
                    sets: relevantSets
                )
            )
        }

        return points
    }

    static func isNewPR(
        weight: Double,
        reps: Int,
        exerciseId: String,
        excludingSetId: UUID? = nil,
        in sessions: [WorkoutSession]
    ) -> Bool {
        guard weight > 0, reps > 0 else { return false }
        let candidate = estimated1RM(weight: weight, reps: reps, formula: .epley)
        guard candidate > 0 else { return false }

        var previousBest = 0.0
        for session in sessions {
            for exercise in session.exercises where exercise.exerciseId == exerciseId {
                for set in exercise.sets where set.isCompleted && set.setType != .warmup && set.id != excludingSetId {
                    let score = estimated1RM(weight: set.weight, reps: set.reps, formula: .epley)
                    if score > previousBest {
                        previousBest = score
                    }
                }
            }
        }

        return previousBest > 0 && candidate > previousBest
    }

    static func weeklyVolumeByMuscle(
        in sessions: [WorkoutSession],
        weeksAgo: Int = 0
    ) -> [MuscleWeeklyVolume] {
        var calendar = Calendar(identifier: .iso8601)
        calendar.firstWeekday = 2

        let now = Date()
        guard let currentWeekStart = calendar.dateInterval(of: .weekOfYear, for: now)?.start,
              let targetWeekStart = calendar.date(byAdding: .weekOfYear, value: -max(0, weeksAgo), to: currentWeekStart),
              let targetWeekEnd = calendar.date(byAdding: .weekOfYear, value: 1, to: targetWeekStart) else {
            return MuscleGroup.allCases.map { MuscleWeeklyVolume(id: $0, muscle: $0, volume: 0, sets: 0) }
        }

        var volumes: [MuscleGroup: Double] = [:]
        var setCounts: [MuscleGroup: Int] = [:]

        for session in sessions where session.isCompleted {
            let date = session.endedAt ?? session.startedAt
            guard date >= targetWeekStart && date < targetWeekEnd else { continue }

            for exercise in session.exercises {
                let muscle = exercise.primaryMuscle
                for set in exercise.sets where set.isCompleted && set.setType != .warmup {
                    volumes[muscle, default: 0] += set.volume
                    setCounts[muscle, default: 0] += 1
                }
            }
        }

        return MuscleGroup.allCases.map { muscle in
            MuscleWeeklyVolume(
                id: muscle,
                muscle: muscle,
                volume: volumes[muscle, default: 0],
                sets: setCounts[muscle, default: 0]
            )
        }
    }

    static func currentStreak(in sessions: [WorkoutSession]) -> Int {
        let calendar = Calendar.current
        let workoutDates = Set(
            sessions
                .filter(\.isCompleted)
                .map { calendar.startOfDay(for: $0.endedAt ?? $0.startedAt) }
        )

        guard !workoutDates.isEmpty else { return 0 }

        let today = calendar.startOfDay(for: .now)
        let startDay: Date
        if workoutDates.contains(today) {
            startDay = today
        } else if let yesterday = calendar.date(byAdding: .day, value: -1, to: today),
                  workoutDates.contains(yesterday) {
            startDay = yesterday
        } else {
            return 0
        }

        var streak = 0
        var cursor = startDay
        while workoutDates.contains(cursor) {
            streak += 1
            guard let previousDay = calendar.date(byAdding: .day, value: -1, to: cursor) else {
                break
            }
            cursor = previousDay
        }
        return streak
    }

    static func workoutDays(in sessions: [WorkoutSession], forMonth date: Date) -> Set<Date> {
        let calendar = Calendar.current
        let targetComponents = calendar.dateComponents([.year, .month], from: date)

        return Set(
            sessions
                .filter(\.isCompleted)
                .compactMap { session -> Date? in
                    let sessionDate = session.endedAt ?? session.startedAt
                    let comps = calendar.dateComponents([.year, .month], from: sessionDate)
                    guard comps.year == targetComponents.year,
                          comps.month == targetComponents.month else {
                        return nil
                    }
                    return calendar.startOfDay(for: sessionDate)
                }
        )
    }

    static func recentPRs(in sessions: [WorkoutSession], limit: Int = 15) -> [PersonalRecord] {
        let sortedSessions = sessions
            .filter(\.isCompleted)
            .sorted { ($0.endedAt ?? $0.startedAt) < ($1.endedAt ?? $1.startedAt) }

        var bestByExercise: [String: Double] = [:]
        var records: [PersonalRecord] = []

        for session in sortedSessions {
            let sessionDate = session.endedAt ?? session.startedAt
            for exercise in session.sortedExercises {
                let validSets = exercise.sortedSets.filter {
                    $0.isCompleted && $0.setType != .warmup && $0.weight > 0 && $0.reps > 0
                }
                for set in validSets {
                    let score = estimated1RM(weight: set.weight, reps: set.reps, formula: .epley)
                    let previousBest = bestByExercise[exercise.exerciseId]
                    if let previousBest {
                        if score > previousBest || set.isPR {
                            bestByExercise[exercise.exerciseId] = max(previousBest, score)
                            records.append(
                                PersonalRecord(
                                    id: set.id,
                                    exerciseId: exercise.exerciseId,
                                    exerciseName: exercise.exerciseName,
                                    weight: set.weight,
                                    reps: set.reps,
                                    estimated1RM: score,
                                    date: set.completedAt ?? sessionDate
                                )
                            )
                        }
                    } else {
                        bestByExercise[exercise.exerciseId] = score
                        if set.isPR {
                            records.append(
                                PersonalRecord(
                                    id: set.id,
                                    exerciseId: exercise.exerciseId,
                                    exerciseName: exercise.exerciseName,
                                    weight: set.weight,
                                    reps: set.reps,
                                    estimated1RM: score,
                                    date: set.completedAt ?? sessionDate
                                )
                            )
                        }
                    }
                }
            }
        }

        return Array(
            records
                .sorted { $0.date > $1.date }
                .prefix(max(0, limit))
        )
    }

    static func formatWeight(_ w: Double) -> String {
        let rounded = (w * 100).rounded() / 100
        if rounded == rounded.rounded() {
            return String(format: "%.0f", rounded)
        } else if (rounded * 10).rounded() == rounded * 10 {
            return String(format: "%.1f", rounded)
        } else {
            return String(format: "%.2f", rounded)
        }
    }

    static func formatDuration(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded()))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let secs = total % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        }
        return String(format: "%02d:%02d", minutes, secs)
    }
}
