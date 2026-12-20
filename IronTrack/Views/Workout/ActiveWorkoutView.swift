import SwiftData
import SwiftUI

struct ActiveWorkoutView: View {
    var showsEmbeddedTimer: Bool = false
    var onShowTemplates: (() -> Void)? = nil

    @Environment(\.modelContext) private var context
    @Environment(ActiveWorkoutViewModel.self) private var workoutVM
    @Environment(RestTimerService.self) private var restTimer

    @Query(sort: \WorkoutSession.startedAt, order: .reverse) private var allSessions: [WorkoutSession]
    @Query(sort: \WorkoutTemplate.createdAt) private var templates: [WorkoutTemplate]

    @State private var showExercisePicker = false
    @State private var showFinishConfirmation = false
    @State private var showDiscardConfirmation = false
    @State private var showSessionNotes = false
    @State private var summaryPayload: WorkoutSummaryPayload?

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                AppTheme.background
                    .ignoresSafeArea()

                if let session = workoutVM.activeSession {
                    activeSessionContent(session)
                } else {
                    emptyStartContent
                }

                if let prMessage = workoutVM.lastPRBanner {
                    prToastBanner(prMessage)
                        .padding(.top, 8)
                        .zIndex(10)
                }
            }
            .navigationTitle(workoutVM.activeSession == nil ? "Séance" : "")
            .navigationBarTitleDisplayMode(workoutVM.activeSession == nil ? .large : .inline)
            .toolbar {
                if workoutVM.activeSession != nil {
                    ToolbarItem(placement: .topBarLeading) {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(AppTheme.accent)
                                .frame(width: 8, height: 8)
                            Text(workoutVM.formattedElapsed)
                                .font(.system(size: 16, weight: .bold, design: .monospaced))
                                .foregroundStyle(AppTheme.accent)
                                .contentTransition(.numericText())
                        }
                    }

                    ToolbarItemGroup(placement: .topBarTrailing) {
                        Menu {
                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                    showSessionNotes.toggle()
                                }
                            } label: {
                                Label(
                                    showSessionNotes ? "Masquer les notes" : "Notes de séance",
                                    systemImage: "note.text"
                                )
                            }

                            Button {
                                HapticManager.tap()
                                showExercisePicker = true
                            } label: {
                                Label("Ajouter un exercice", systemImage: "plus.circle")
                            }

                            if let onShowTemplates {
                                Button {
                                    HapticManager.tap()
                                    onShowTemplates()
                                } label: {
                                    Label("Voir les programmes", systemImage: "list.bullet.clipboard")
                                }
                            }

                            Divider()

                            Button(role: .destructive) {
                                HapticManager.warning()
                                showDiscardConfirmation = true
                            } label: {
                                Label("Annuler la séance", systemImage: "trash")
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .font(.system(size: 18))
                                .foregroundStyle(AppTheme.textSecondary)
                        }

                        Button {
                            showFinishConfirmation = true
                        } label: {
                            Text("Terminer")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(Color.black)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 6)
                                .background(AppTheme.accent, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .sheet(isPresented: $showExercisePicker) {
                ExercisePickerSheet(
                    excludedExerciseIds: Set(workoutVM.activeSession?.exercises.map(\.exerciseId) ?? [])
                ) { exercise in
                    workoutVM.addExercise(exercise, context: context)
                }
            }
            .alert("Terminer la séance ?", isPresented: $showFinishConfirmation) {
                Button("Continuer", role: .cancel) {}
                Button("Terminer") {
                    guard let session = workoutVM.activeSession else { return }
                    let profile = UserProfileStore.shared
                    let capturedName = session.name
                    let capturedDuration = workoutVM.elapsedSeconds
                    let capturedVolume = session.totalVolume
                    let capturedSets = session.totalSetsCompleted
                    let deltas = StrengthStandards.evaluateSessionDeltas(
                        session: session,
                        allSessions: allSessions,
                        bodyweightKg: profile.bodyweightKg,
                        sex: profile.sex
                    )
                    workoutVM.finishWorkout(context: context, timer: restTimer)
                    HapticManager.success()
                    summaryPayload = WorkoutSummaryPayload(
                        sessionName: capturedName,
                        durationSeconds: capturedDuration,
                        totalVolume: capturedVolume,
                        totalSets: capturedSets,
                        deltas: deltas
                    )
                }
            } message: {
                if let session = workoutVM.activeSession {
                    Text(
                        "\(session.totalSetsCompleted) séries · \(StatsCalculator.formatWeight(session.totalVolume)) kg de volume · \(workoutVM.formattedElapsed)"
                    )
                }
            }
            .sheet(item: $summaryPayload) { payload in
                WorkoutSummarySheet(
                    sessionName: payload.sessionName,
                    durationSeconds: payload.durationSeconds,
                    totalVolume: payload.totalVolume,
                    totalSets: payload.totalSets,
                    deltas: payload.deltas
                ) {
                    summaryPayload = nil
                }
            }
            .alert("Annuler la séance ?", isPresented: $showDiscardConfirmation) {
                Button("Garder", role: .cancel) {}
                Button("Supprimer la séance", role: .destructive) {
                    HapticManager.warning()
                    workoutVM.discardWorkout(context: context, timer: restTimer)
                }
            } message: {
                Text("Toutes les séries enregistrées durant cette séance seront définitivement supprimées.")
            }
            .safeAreaInset(edge: .bottom) {
                if showsEmbeddedTimer && (restTimer.remainingSeconds > 0 || restTimer.isRunning) {
                    RestTimerBannerView()
                        .padding(.bottom, 8)
                }
            }
        }
    }

    // MARK: - Active Session

    @ViewBuilder
    private func activeSessionContent(_ session: WorkoutSession) -> some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                SessionHeaderCard(
                    session: session,
                    formattedElapsed: workoutVM.formattedElapsed,
                    showNotes: showSessionNotes,
                    onCommit: { workoutVM.saveContext(context) }
                )

                if session.sortedExercises.isEmpty {
                    emptyExercisesPrompt
                } else {
                    ForEach(session.sortedExercises) { sessionExercise in
                        ExerciseCardView(
                            sessionExercise: sessionExercise,
                            sessionId: session.id,
                            allSessions: allSessions,
                            onAddSet: {
                                HapticManager.light()
                                workoutVM.addSet(to: sessionExercise, context: context)
                            },
                            onDeleteSet: { set in
                                HapticManager.warning()
                                workoutVM.deleteSet(set, from: sessionExercise, context: context)
                            },
                            onToggleComplete: { set in
                                workoutVM.toggleComplete(
                                    set,
                                    in: sessionExercise,
                                    allSessions: allSessions,
                                    timer: restTimer,
                                    context: context
                                )
                                if set.isPR && set.isCompleted {
                                    HapticManager.pr()
                                }
                            },
                            onRemoveExercise: {
                                HapticManager.warning()
                                workoutVM.removeExercise(sessionExercise, context: context)
                            },
                            onCommit: {
                                workoutVM.saveContext(context)
                            }
                        )
                    }
                }

                Button {
                    HapticManager.tap()
                    showExercisePicker = true
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 18, weight: .bold))
                        Text("Ajouter un exercice")
                            .font(.headline.weight(.bold))
                    }
                    .foregroundStyle(Color.black)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(AppTheme.accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .shadow(color: AppTheme.accent.opacity(0.25), radius: 10, x: 0, y: 4)
                }
                .buttonStyle(.plain)
                .padding(.top, 4)

                Button(role: .destructive) {
                    showDiscardConfirmation = true
                } label: {
                    Text("Annuler la séance")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.danger)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(AppTheme.danger.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
                .padding(.top, 4)
            }
            .padding(.horizontal, 14)
            .padding(.top, 10)
            .padding(.bottom, 100)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private var emptyExercisesPrompt: some View {
        VStack(spacing: 10) {
            Image(systemName: "dumbbell")
                .font(.system(size: 36))
                .foregroundStyle(AppTheme.textSecondary.opacity(0.6))
            Text("Aucun exercice dans cette séance")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)
            Text("Ajoute ton premier exercice pour commencer à noter tes séries.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .ironCard()
    }

    // MARK: - Empty / Start State

    private var emptyStartContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Hero card
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 10) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(AppTheme.accent.opacity(0.18))
                                .frame(width: 44, height: 44)
                            Image(systemName: "bolt.fill")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(AppTheme.accent)
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Prêt à t'entraîner ?")
                                .font(.title3.weight(.bold))
                                .foregroundStyle(AppTheme.textPrimary)
                            Text("Suivi ultra-rapide · Minuteur auto · Détection de PR")
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                    }

                    Button {
                        workoutVM.startFreeWorkout(context: context)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "play.fill")
                                .font(.system(size: 16, weight: .bold))
                            Text("Démarrer une séance libre")
                                .font(.headline.weight(.bold))
                        }
                        .foregroundStyle(Color.black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(AppTheme.accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .shadow(color: AppTheme.accent.opacity(0.3), radius: 10, x: 0, y: 4)
                    }
                    .buttonStyle(.plain)
                }
                .ironCard(elevated: true, padding: 18)

                // Quick template launch
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Démarrage rapide")
                            .font(.headline.weight(.bold))
                            .foregroundStyle(AppTheme.textPrimary)
                        Spacer()
                        Text("\(templates.count) programme\(templates.count > 1 ? "s" : "")")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.textSecondary)
                    }

                    if templates.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "list.bullet.clipboard")
                                .font(.title2)
                                .foregroundStyle(AppTheme.textSecondary)
                            Text("Aucun programme enregistré")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(AppTheme.textPrimary)
                            Text("Crée tes routines dans l'onglet Programmes pour lancer tes séances en 1 tap.")
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                        .ironCard()
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(templates) { template in
                                quickTemplateCard(template)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 100)
        }
    }

    private func quickTemplateCard(_ template: WorkoutTemplate) -> some View {
        let accentColor = Color(hex: template.colorHex)
        let previewNames = template.sortedExercises.prefix(3).map(\.exerciseName)
        let extraCount = max(0, template.exercises.count - previewNames.count)

        return HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(accentColor)
                .frame(width: 4)

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(template.name)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(AppTheme.textPrimary)
                        .lineLimit(1)

                    Text("\(template.exercises.count) exo")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(accentColor)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(accentColor.opacity(0.16), in: Capsule())
                }

                if !previewNames.isEmpty {
                    let suffix = extraCount > 0 ? " +\(extraCount)" : ""
                    Text(previewNames.joined(separator: " · ") + suffix)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                        .lineLimit(1)
                }

                if let lastUsed = template.lastUsedAt {
                    Text("Dernière fois : \(lastUsed.formatted(.relative(presentation: .named)))")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary.opacity(0.8))
                }
            }

            Spacer(minLength: 8)

            Button {
                workoutVM.startWorkout(from: template, context: context)
            } label: {
                Text("Lancer")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color.black)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(accentColor, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .ironCard(padding: 12)
    }

    // MARK: - PR Toast Banner

    private func prToastBanner(_ message: String) -> some View {
        Button {
            workoutVM.dismissPRBanner()
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "trophy.fill")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Color(hex: "#FFD60A"))

                Text(message)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(2)

                Spacer(minLength: 4)

                Image(systemName: "xmark")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.textSecondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(AppTheme.surfaceElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Color(hex: "#FFD60A").opacity(0.65), lineWidth: 1.5)
            )
            .shadow(color: Color(hex: "#FFD60A").opacity(0.25), radius: 14, x: 0, y: 6)
            .padding(.horizontal, 16)
        }
        .buttonStyle(.plain)
        .transition(.move(edge: .top).combined(with: .opacity))
    }
}

// MARK: - Summary Payload

private struct WorkoutSummaryPayload: Identifiable {
    let id = UUID()
    let sessionName: String
    let durationSeconds: TimeInterval
    let totalVolume: Double
    let totalSets: Int
    let deltas: [ExerciseRankDelta]
}

// MARK: - Session Header Card

private struct SessionHeaderCard: View {
    @Bindable var session: WorkoutSession
    let formattedElapsed: String
    let showNotes: Bool
    let onCommit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 8) {
                TextField("Nom de la séance", text: $session.name)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .submitLabel(.done)
                    .onSubmit {
                        onCommit()
                    }
                    .onChange(of: session.name) { _, _ in
                        onCommit()
                    }

                Image(systemName: "pencil")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }

            HStack(spacing: 10) {
                kpiPill(
                    title: "Durée",
                    value: formattedElapsed,
                    tint: AppTheme.accent,
                    icon: "clock.fill"
                )
                kpiPill(
                    title: "Volume",
                    value: "\(StatsCalculator.formatWeight(session.totalVolume)) kg",
                    tint: AppTheme.accentSecondary,
                    icon: "scalemass.fill"
                )
                kpiPill(
                    title: "Séries",
                    value: "\(session.totalSetsCompleted)",
                    tint: AppTheme.warning,
                    icon: "checkmark.circle.fill"
                )
            }

            if showNotes || !session.notes.isEmpty {
                TextField("Notes de séance (forme, énergie, blessures...)", text: $session.notes, axis: .vertical)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textPrimary)
                    .padding(10)
                    .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(AppTheme.border, lineWidth: 1)
                    )
                    .lineLimit(1...4)
                    .onChange(of: session.notes) { _, _ in
                        onCommit()
                    }
            }
        }
        .ironCard(elevated: true)
    }

    private func kpiPill(title: String, value: String, tint: Color, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.caption2)
                    .foregroundStyle(tint)
                Text(title)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(AppTheme.textSecondary)
            }
            Text(value)
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundStyle(AppTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(AppTheme.border, lineWidth: 1)
        )
    }
}

// MARK: - Exercise Card View

private struct ExerciseCardView: View {
    @Bindable var sessionExercise: SessionExercise
    let sessionId: UUID
    let allSessions: [WorkoutSession]
    let onAddSet: () -> Void
    let onDeleteSet: (WorkoutSet) -> Void
    let onToggleComplete: (WorkoutSet) -> Void
    let onRemoveExercise: () -> Void
    let onCommit: () -> Void

    @State private var showNotes = false

    private let restPresets = [60, 90, 120, 180]

    private var muscleColor: Color {
        AppTheme.muscleColor(for: sessionExercise.primaryMuscle)
    }

    var body: some View {
        let previousSets = StatsCalculator.previousPerformance(
            for: sessionExercise.exerciseId,
            excludingSessionId: sessionId,
            in: allSessions
        )

        VStack(alignment: .leading, spacing: 10) {
            // Card header
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(sessionExercise.exerciseName)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(AppTheme.textPrimary)

                    HStack(spacing: 6) {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(muscleColor)
                                .frame(width: 7, height: 7)
                            Text(sessionExercise.primaryMuscle.rawValue)
                        }
                        .ironPill(
                            background: muscleColor.opacity(0.14),
                            foreground: muscleColor,
                            border: muscleColor.opacity(0.35)
                        )

                        HStack(spacing: 4) {
                            Image(systemName: sessionExercise.equipment.icon)
                                .font(.caption2)
                            Text(sessionExercise.equipment.rawValue)
                        }
                        .ironPill(
                            background: AppTheme.surfaceElevated,
                            foreground: AppTheme.textSecondary,
                            border: AppTheme.border
                        )
                    }
                }

                Spacer(minLength: 4)

                Menu {
                    Button {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                            showNotes.toggle()
                        }
                    } label: {
                        Label(
                            showNotes ? "Masquer les notes" : "Notes d'exercice",
                            systemImage: "note.text"
                        )
                    }

                    Button {
                        onAddSet()
                    } label: {
                        Label("Ajouter une série", systemImage: "plus.circle")
                    }

                    Divider()

                    Button(role: .destructive) {
                        onRemoveExercise()
                    } label: {
                        Label("Supprimer l'exercice", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(AppTheme.textSecondary)
                        .frame(width: 32, height: 32)
                        .background(AppTheme.surfaceElevated, in: Circle())
                }
            }

            // Quick rest selector
            HStack(spacing: 6) {
                Image(systemName: "timer")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)

                Text("Repos")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)

                ForEach(restPresets, id: \.self) { seconds in
                    let isSelected = sessionExercise.restSeconds == seconds
                    Button {
                        sessionExercise.restSeconds = seconds
                        onCommit()
                        HapticManager.selection()
                    } label: {
                        Text("\(seconds)s")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(isSelected ? Color.black : AppTheme.textSecondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                isSelected ? AppTheme.accent : AppTheme.surfaceElevated,
                                in: Capsule()
                            )
                            .overlay(
                                Capsule().strokeBorder(isSelected ? AppTheme.accent : AppTheme.border, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }

                Spacer(minLength: 0)
            }

            // Collapsible notes
            if showNotes || !sessionExercise.notes.isEmpty {
                TextField("Notes techniques, réglages machine...", text: $sessionExercise.notes, axis: .vertical)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textPrimary)
                    .padding(8)
                    .background(AppTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(AppTheme.border, lineWidth: 1)
                    )
                    .lineLimit(1...3)
                    .onChange(of: sessionExercise.notes) { _, _ in
                        onCommit()
                    }
            }

            // Table column headers
            HStack(spacing: 6) {
                Text("SÉRIE")
                    .frame(width: 30)
                Text("PRÉC.")
                    .frame(width: 68)
                Text("KG")
                    .frame(maxWidth: .infinity)
                Text("REPS")
                    .frame(width: 58)
                Text("INT.")
                    .frame(width: 34)
                Text("OK")
                    .frame(width: 40)
            }
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(AppTheme.textSecondary)
            .padding(.horizontal, 6)
            .padding(.top, 2)

            // Sets list
            let sortedSets = sessionExercise.sortedSets
            VStack(spacing: 4) {
                ForEach(Array(sortedSets.enumerated()), id: \.element.id) { index, workoutSet in
                    let workingIndex = sortedSets.prefix(index + 1).filter { $0.setType == .working }.count
                    let prevSummary = StatsCalculator.previousSummaryText(
                        for: sessionExercise.exerciseId,
                        setOrder: workoutSet.order,
                        excludingSessionId: sessionId,
                        in: allSessions
                    )
                    let prevSet = previousSets.first(where: { $0.order == workoutSet.order })

                    SetRowView(
                        set: workoutSet,
                        displayIndex: max(1, workingIndex),
                        previousText: prevSummary,
                        previousWeight: prevSet?.weight,
                        previousReps: prevSet?.reps,
                        onToggleComplete: { onToggleComplete(workoutSet) },
                        onDelete: { onDeleteSet(workoutSet) },
                        onCommit: onCommit
                    )
                }
            }

            // Add set button
            Button {
                onAddSet()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "plus")
                        .font(.caption.weight(.bold))
                    Text("Ajouter une série")
                        .font(.subheadline.weight(.semibold))
                }
                .foregroundStyle(AppTheme.accentSecondary)
                .frame(maxWidth: .infinity)
                .frame(height: 38)
                .background(AppTheme.accentSecondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(AppTheme.accentSecondary.opacity(0.3), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
            .padding(.top, 2)
        }
        .ironCard(padding: 12)
    }
}

// MARK: - Active Workout Mini Bar

struct ActiveWorkoutMiniBar: View {
    var onTap: () -> Void = {}

    @Environment(ActiveWorkoutViewModel.self) private var workoutVM

    var body: some View {
        if let session = workoutVM.activeSession {
            Button(action: onTap) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(AppTheme.accent.opacity(0.2))
                            .frame(width: 34, height: 34)
                        Circle()
                            .fill(AppTheme.accent)
                            .frame(width: 10, height: 10)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(session.name)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(AppTheme.textPrimary)
                            .lineLimit(1)

                        Text("\(session.totalSetsCompleted) séries · \(StatsCalculator.formatWeight(session.totalVolume)) kg")
                            .font(.caption2)
                            .foregroundStyle(AppTheme.textSecondary)
                    }

                    Spacer()

                    Text(workoutVM.formattedElapsed)
                        .font(.system(size: 14, weight: .bold, design: .monospaced))
                        .foregroundStyle(AppTheme.accent)
                        .contentTransition(.numericText())

                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(AppTheme.textSecondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(AppTheme.surfaceElevated.opacity(0.97))
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(AppTheme.accent.opacity(0.45), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.45), radius: 12, x: 0, y: 6)
                .padding(.horizontal, 12)
            }
            .buttonStyle(.plain)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }
}

// MARK: - Reusable Exercise Picker Sheet

struct ExercisePickerSheet: View {
    var excludedExerciseIds: Set<String> = []
    let onSelect: (Exercise) -> Void

    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Exercise.name) private var exercises: [Exercise]

    @State private var searchText = ""
    @State private var selectedMuscle: MuscleGroup?
    @State private var selectedEquipment: Equipment?
    @State private var trendingOnly = false

    private var filteredExercises: [Exercise] {
        let baseFiltered = exercises.filter { exercise in
            if trendingOnly && !exercise.isTrending {
                return false
            }
            if let selectedMuscle, exercise.primaryMuscle != selectedMuscle {
                return false
            }
            if let selectedEquipment, exercise.equipment != selectedEquipment {
                return false
            }
            return true
        }
        return ExerciseSearch.filterAndSort(
            baseFiltered,
            query: searchText,
            aliasesProvider: ExerciseCatalog.aliases(for:)
        )
    }

    private func aliasHint(for exercise: Exercise) -> String? {
        guard !exercise.isCustom else { return nil }
        let aliases = ExerciseCatalog.aliases(for: exercise.id)
        return aliases.first
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                VStack(spacing: 10) {
                    // Muscle filter chips
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            filterChip(
                                title: "Tendances",
                                icon: "sparkles",
                                isSelected: trendingOnly,
                                tint: AppTheme.warning
                            ) {
                                trendingOnly.toggle()
                            }

                            filterChip(
                                title: "Tous",
                                isSelected: selectedMuscle == nil,
                                tint: AppTheme.accent
                            ) {
                                selectedMuscle = nil
                            }

                            ForEach(MuscleGroup.allCases) { muscle in
                                filterChip(
                                    title: muscle.rawValue,
                                    isSelected: selectedMuscle == muscle,
                                    tint: AppTheme.muscleColor(for: muscle)
                                ) {
                                    selectedMuscle = (selectedMuscle == muscle) ? nil : muscle
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                    }

                    // Equipment filter chips
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            filterChip(
                                title: "Tout matos",
                                isSelected: selectedEquipment == nil,
                                tint: AppTheme.accentSecondary
                            ) {
                                selectedEquipment = nil
                            }

                            ForEach(Equipment.allCases) { equipment in
                                filterChip(
                                    title: equipment.rawValue,
                                    icon: equipment.icon,
                                    isSelected: selectedEquipment == equipment,
                                    tint: AppTheme.accentSecondary
                                ) {
                                    selectedEquipment = (selectedEquipment == equipment) ? nil : equipment
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                }
                .padding(.vertical, 10)
                .background(AppTheme.surface)

                Divider()
                    .overlay(AppTheme.border)

                List {
                    ForEach(filteredExercises) { exercise in
                        let isAlreadyAdded = excludedExerciseIds.contains(exercise.id)
                        Button {
                            HapticManager.light()
                            onSelect(exercise)
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                Circle()
                                    .fill(AppTheme.muscleColor(for: exercise.primaryMuscle))
                                    .frame(width: 10, height: 10)

                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 6) {
                                        Text(exercise.name)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(AppTheme.textPrimary)

                                        if exercise.isTrending {
                                            Image(systemName: "star.fill")
                                                .font(.system(size: 10))
                                                .foregroundStyle(AppTheme.warning)
                                        }
                                    }

                                    if let hint = aliasHint(for: exercise) {
                                        Text(hint)
                                            .font(.caption2)
                                            .foregroundStyle(AppTheme.textSecondary.opacity(0.85))
                                            .lineLimit(1)
                                    }

                                    HStack(spacing: 6) {
                                        Text(exercise.primaryMuscle.rawValue)
                                            .foregroundStyle(AppTheme.muscleColor(for: exercise.primaryMuscle))
                                        Text("·")
                                            .foregroundStyle(AppTheme.textSecondary)
                                        Text(exercise.equipment.rawValue)
                                            .foregroundStyle(AppTheme.textSecondary)
                                    }
                                    .font(.caption)
                                }

                                Spacer()

                                if isAlreadyAdded {
                                    Text("Ajouté")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(AppTheme.accent)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(AppTheme.accent.opacity(0.14), in: Capsule())
                                } else {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.system(size: 20))
                                        .foregroundStyle(AppTheme.accent)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .listRowBackground(AppTheme.background)
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .background(AppTheme.background)
                .overlay {
                    if filteredExercises.isEmpty {
                        ContentUnavailableView(
                            "Aucun exercice trouvé",
                            systemImage: "magnifyingglass",
                            description: Text("Essaie un autre mot-clé ou retire les filtres.")
                        )
                    }
                }
            }
            .background(AppTheme.background)
            .navigationTitle("Choisir un exercice")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Rechercher un exercice...")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fermer") {
                        dismiss()
                    }
                    .foregroundStyle(AppTheme.textSecondary)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func filterChip(
        title: String,
        icon: String? = nil,
        isSelected: Bool,
        tint: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            HapticManager.selection()
            action()
        } label: {
            HStack(spacing: 4) {
                if let icon {
                    Image(systemName: icon)
                        .font(.caption2.weight(.semibold))
                }
                Text(title)
                    .font(.caption.weight(.semibold))
            }
            .foregroundStyle(isSelected ? Color.black : AppTheme.textPrimary)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(isSelected ? tint : AppTheme.surfaceElevated, in: Capsule())
            .overlay(
                Capsule().strokeBorder(isSelected ? tint : AppTheme.border, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}
