import Foundation
import SwiftData
import SwiftUI
import UIKit

@MainActor
@Observable
final class ActiveWorkoutViewModel {
    var activeSession: WorkoutSession?
    var elapsedSeconds: TimeInterval = 0
    var isShowingFullWorkout: Bool = false
    var lastPRBanner: String?

    private var elapsedTask: Task<Void, Never>?
    private var prBannerTask: Task<Void, Never>?

    var formattedElapsed: String {
        StatsCalculator.formatDuration(elapsedSeconds)
    }

    var totalVolume: Double {
        activeSession?.totalVolume ?? 0
    }

    var totalSetsCompleted: Int {
        activeSession?.totalSetsCompleted ?? 0
    }

    // MARK: - Session Lifecycle

    func startFreeWorkout(context: ModelContext, name: String = "Séance libre") {
        let session = WorkoutSession(
            name: name,
            templateId: nil,
            startedAt: .now,
            endedAt: nil,
            isCompleted: false,
            notes: ""
        )
        context.insert(session)
        saveContext(context)

        activeSession = session
        elapsedSeconds = 0
        lastPRBanner = nil
        startElapsedTimer()

        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    func startWorkout(from template: WorkoutTemplate, context: ModelContext) {
        template.lastUsedAt = .now

        let allExercises = (try? context.fetch(FetchDescriptor<Exercise>())) ?? []
        let exercisesById = Dictionary(uniqueKeysWithValues: allExercises.map { ($0.id, $0) })

        let allSessions = (try? context.fetch(FetchDescriptor<WorkoutSession>())) ?? []

        let session = WorkoutSession(
            name: template.name,
            templateId: template.id,
            startedAt: .now,
            endedAt: nil,
            isCompleted: false,
            notes: template.notes
        )
        context.insert(session)

        for (index, templateExercise) in template.sortedExercises.enumerated() {
            let catalogExercise = exercisesById[templateExercise.exerciseId]
            let primaryMuscle = catalogExercise?.primaryMuscle ?? .chest
            let equipment = catalogExercise?.equipment ?? .barbell

            let sessionExercise = SessionExercise(
                exerciseId: templateExercise.exerciseId,
                exerciseName: templateExercise.exerciseName,
                primaryMuscle: primaryMuscle,
                equipment: equipment,
                order: index,
                restSeconds: templateExercise.defaultRestSeconds,
                notes: templateExercise.notes
            )
            context.insert(sessionExercise)
            session.exercises.append(sessionExercise)

            let previousSets = StatsCalculator.previousPerformance(
                for: templateExercise.exerciseId,
                excludingSessionId: session.id,
                in: allSessions
            )
            let targetRepsFallback = Self.parseTargetReps(templateExercise.targetReps)
            let setCount = max(1, templateExercise.defaultSets)

            for setIndex in 0..<setCount {
                let prevMatch = previousSets.first(where: { $0.order == setIndex })
                    ?? (setIndex < previousSets.count ? previousSets[setIndex] : previousSets.last)

                let newSet = WorkoutSet(
                    order: setIndex,
                    weight: prevMatch?.weight ?? 0,
                    reps: prevMatch?.reps ?? targetRepsFallback,
                    setType: .working,
                    isCompleted: false,
                    isPR: false
                )
                context.insert(newSet)
                sessionExercise.sets.append(newSet)
            }
        }

        saveContext(context)

        activeSession = session
        elapsedSeconds = 0
        lastPRBanner = nil
        startElapsedTimer()

        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    func resumeUnfinishedSessionIfNeeded(context: ModelContext) {
        let descriptor = FetchDescriptor<WorkoutSession>(
            predicate: #Predicate<WorkoutSession> { !$0.isCompleted },
            sortBy: [SortDescriptor(\.startedAt, order: .reverse)]
        )

        guard let unfinished = try? context.fetch(descriptor).first else {
            return
        }

        activeSession = unfinished
        elapsedSeconds = max(0, Date.now.timeIntervalSince(unfinished.startedAt))
        startElapsedTimer()
    }

    func finishWorkout(context: ModelContext, timer: RestTimerService) {
        guard let session = activeSession else { return }

        session.endedAt = .now
        session.isCompleted = true
        timer.stop()
        stopElapsedTimer()
        dismissPRBanner()

        saveContext(context)

        activeSession = nil
        elapsedSeconds = 0

        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    func discardWorkout(context: ModelContext, timer: RestTimerService) {
        guard let session = activeSession else { return }

        timer.stop()
        stopElapsedTimer()
        dismissPRBanner()

        context.delete(session)
        saveContext(context)

        activeSession = nil
        elapsedSeconds = 0

        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }

    // MARK: - Exercises

    func addExercise(_ exercise: Exercise, context: ModelContext) {
        guard let session = activeSession else { return }

        let nextOrder = (session.sortedExercises.last?.order ?? -1) + 1
        let sessionExercise = SessionExercise(
            exerciseId: exercise.id,
            exerciseName: exercise.name,
            primaryMuscle: exercise.primaryMuscle,
            equipment: exercise.equipment,
            order: nextOrder,
            restSeconds: 90,
            notes: ""
        )
        context.insert(sessionExercise)
        session.exercises.append(sessionExercise)

        let allSessions = (try? context.fetch(FetchDescriptor<WorkoutSession>())) ?? []
        let prevSets = StatsCalculator.previousPerformance(
            for: exercise.id,
            excludingSessionId: session.id,
            in: allSessions
        )
        let firstPrev = prevSets.first

        let initialSet = WorkoutSet(
            order: 0,
            weight: firstPrev?.weight ?? 0,
            reps: firstPrev?.reps ?? 10,
            setType: .working,
            isCompleted: false,
            isPR: false
        )
        context.insert(initialSet)
        sessionExercise.sets.append(initialSet)

        saveContext(context)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func removeExercise(_ sessionExercise: SessionExercise, context: ModelContext) {
        guard let session = activeSession else { return }

        session.exercises.removeAll { $0.id == sessionExercise.id }
        context.delete(sessionExercise)

        for (idx, item) in session.sortedExercises.enumerated() {
            item.order = idx
        }

        saveContext(context)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    // MARK: - Sets

    func addSet(to sessionExercise: SessionExercise, context: ModelContext) {
        let lastSet = sessionExercise.sortedSets.last
        let nextOrder = (lastSet?.order ?? -1) + 1

        let newSet = WorkoutSet(
            order: nextOrder,
            weight: lastSet?.weight ?? 0,
            reps: lastSet?.reps ?? 10,
            setType: lastSet?.setType ?? .working,
            isCompleted: false,
            isPR: false
        )
        context.insert(newSet)
        sessionExercise.sets.append(newSet)

        saveContext(context)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func deleteSet(_ set: WorkoutSet, from sessionExercise: SessionExercise, context: ModelContext) {
        sessionExercise.sets.removeAll { $0.id == set.id }
        context.delete(set)

        for (idx, item) in sessionExercise.sortedSets.enumerated() {
            item.order = idx
        }

        saveContext(context)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func toggleComplete(
        _ set: WorkoutSet,
        in sessionExercise: SessionExercise,
        allSessions: [WorkoutSession],
        timer: RestTimerService,
        context: ModelContext
    ) {
        if set.isCompleted {
            set.isCompleted = false
            set.isPR = false
            set.completedAt = nil
            saveContext(context)
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            return
        }

        set.isCompleted = true
        set.completedAt = .now

        let eligibleForPR = set.setType != .warmup && set.weight > 0 && set.reps > 0
        let hitPR = eligibleForPR && StatsCalculator.isNewPR(
            weight: set.weight,
            reps: set.reps,
            exerciseId: sessionExercise.exerciseId,
            excludingSetId: set.id,
            in: allSessions
        )
        set.isPR = hitPR

        if hitPR {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            let formattedWeight = StatsCalculator.formatWeight(set.weight)
            showPRBanner("PR ! \(sessionExercise.exerciseName) · \(formattedWeight) kg × \(set.reps)")
        } else {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }

        if sessionExercise.restSeconds > 0 {
            timer.start(seconds: sessionExercise.restSeconds, exerciseName: sessionExercise.exerciseName)
        }

        saveContext(context)
    }

    func saveContext(_ context: ModelContext) {
        try? context.save()
        IronTrackBackupManager.scheduleAutoBackup(context: context)
    }

    func dismissPRBanner() {
        prBannerTask?.cancel()
        prBannerTask = nil
        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
            lastPRBanner = nil
        }
    }

    // MARK: - Timers

    private func startElapsedTimer() {
        elapsedTask?.cancel()
        elapsedTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { break }
                guard let self, let session = self.activeSession else { break }
                self.elapsedSeconds = max(0, Date.now.timeIntervalSince(session.startedAt))
            }
        }
    }

    private func stopElapsedTimer() {
        elapsedTask?.cancel()
        elapsedTask = nil
    }

    private func showPRBanner(_ message: String) {
        prBannerTask?.cancel()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            lastPRBanner = message
        }
        prBannerTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            self?.dismissPRBanner()
        }
    }

    // MARK: - Helpers

    private static func parseTargetReps(_ raw: String) -> Int {
        let digits = raw
            .split(whereSeparator: { !$0.isNumber })
            .compactMap { Int($0) }
        return digits.first ?? 10
    }
}
