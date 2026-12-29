import SwiftData
import SwiftUI

struct TrainingHubView: View {
    @Environment(\.modelContext) private var context
    @Environment(ActiveWorkoutViewModel.self) private var workoutVM
    @Environment(RestTimerService.self) private var restTimer

    @Query(sort: \WorkoutTemplate.createdAt) private var templates: [WorkoutTemplate]

    @State private var viewingTemplatesWhileActive = false
    @State private var showCreateTemplate = false
    @State private var templateToEdit: WorkoutTemplate?
    @State private var templateToDelete: WorkoutTemplate?
    @State private var pendingTemplateToLaunch: WorkoutTemplate?
    @State private var pulseActive = false

    private var showingActiveWorkout: Bool {
        workoutVM.activeSession != nil && !viewingTemplatesWhileActive
    }

    var body: some View {
        Group {
            if showingActiveWorkout {
                ActiveWorkoutView(
                    showsEmbeddedTimer: false,
                    onShowTemplates: {
                        HapticManager.tap()
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                            viewingTemplatesWhileActive = true
                        }
                    }
                )
            } else {
                hubContent
            }
        }
        .onChange(of: workoutVM.activeSession?.id) { _, newValue in
            if newValue == nil {
                viewingTemplatesWhileActive = false
            }
        }
    }

    // MARK: - Unified Hub

    private var hubContent: some View {
        NavigationStack {
            ZStack {
                IronAmbientBackground()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        if let activeSession = workoutVM.activeSession {
                            resumeActiveSessionCard(activeSession)
                        }

                        quickStartHeroCard

                        programsSection
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 120)
                }
            }
            .navigationTitle("Entraînement")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        HapticManager.tap()
                        showCreateTemplate = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 22))
                            .foregroundStyle(AppTheme.accent)
                    }
                    .accessibilityLabel("Nouveau programme")
                }
            }
            .sheet(isPresented: $showCreateTemplate) {
                TemplateEditorSheet(templateToEdit: nil)
            }
            .sheet(item: $templateToEdit) { template in
                TemplateEditorSheet(templateToEdit: template)
            }
            .alert("Supprimer ce programme ?", isPresented: Binding(
                get: { templateToDelete != nil },
                set: { if !$0 { templateToDelete = nil } }
            )) {
                Button("Annuler", role: .cancel) {
                    templateToDelete = nil
                }
                Button("Supprimer", role: .destructive) {
                    if let template = templateToDelete {
                        context.delete(template)
                        try? context.save()
                        IronTrackBackupManager.scheduleAutoBackup(context: context)
                        HapticManager.warning()
                        templateToDelete = nil
                    }
                }
            } message: {
                if let template = templateToDelete {
                    Text("Le programme « \(template.name) » sera supprimé. Ton historique de séances reste intact.")
                }
            }
            .alert("Séance déjà en cours", isPresented: Binding(
                get: { pendingTemplateToLaunch != nil },
                set: { if !$0 { pendingTemplateToLaunch = nil } }
            )) {
                Button("Annuler", role: .cancel) {
                    pendingTemplateToLaunch = nil
                }
                Button("Remplacer la séance", role: .destructive) {
                    if let template = pendingTemplateToLaunch {
                        workoutVM.discardWorkout(context: context, timer: restTimer)
                        HapticManager.warning()
                        launchTemplate(template)
                        pendingTemplateToLaunch = nil
                    }
                }
            } message: {
                Text("Une séance est déjà active. Veux-tu la remplacer par ce programme ?")
            }
        }
    }

    // MARK: - Resume Active Session Card

    private func resumeActiveSessionCard(_ session: WorkoutSession) -> some View {
        Button {
            HapticManager.medium()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                viewingTemplatesWhileActive = false
            }
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .stroke(AppTheme.accent.opacity(0.35), lineWidth: 1.5)
                        .frame(width: 44, height: 44)
                        .scaleEffect(pulseActive ? 1.18 : 0.92)
                        .opacity(pulseActive ? 0.25 : 0.9)
                    Circle()
                        .fill(AppTheme.accent.opacity(0.22))
                        .frame(width: 40, height: 40)
                    Circle()
                        .fill(AppTheme.accentGradient)
                        .frame(width: 13, height: 13)
                        .shadow(color: AppTheme.accent.opacity(0.95), radius: 8)
                }
                .onAppear {
                    withAnimation(.easeInOut(duration: 1.25).repeatForever(autoreverses: true)) {
                        pulseActive = true
                    }
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("Reprendre la séance en cours")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(AppTheme.accent)
                        .textCase(.uppercase)
                        .tracking(0.6)

                    Text(session.name)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(AppTheme.textPrimary)
                        .lineLimit(1)

                    Text("\(session.totalSetsCompleted) séries · \(StatsCalculator.formatWeight(session.totalVolume)) kg")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text(workoutVM.formattedElapsed)
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundStyle(AppTheme.accent)
                        .contentTransition(.numericText())

                    Image(systemName: "chevron.right.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(AppTheme.accent)
                }
            }
            .ironCard(elevated: true, cornerRadius: 20, padding: 14, glowColor: AppTheme.accent)
        }
        .buttonStyle(IronPressButtonStyle())
    }

    // MARK: - Quick Start Hero

    private var quickStartHeroCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center, spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .fill(AppTheme.accentGradient)
                        .frame(width: 50, height: 50)
                        .shadow(color: AppTheme.accent.opacity(0.45), radius: 12, y: 4)
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 22, weight: .black))
                        .foregroundStyle(Color.black)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("IRONTRACK PRO")
                        .font(.system(size: 10, weight: .heavy))
                        .tracking(1.6)
                        .foregroundStyle(AppTheme.accent)
                    Text("Prêt à tout casser ?")
                        .font(.title2.weight(.heavy))
                        .foregroundStyle(AppTheme.textPrimary)
                }
                Spacer(minLength: 0)
            }

            HStack(spacing: 8) {
                featureChip(icon: "timer", label: "Chrono auto", tint: AppTheme.accentSecondary)
                featureChip(icon: "trophy.fill", label: "PR live", tint: AppTheme.warning)
                featureChip(icon: "shield.fill", label: "E → S+", tint: AppTheme.accentPurple)
            }

            Button {
                HapticManager.medium()
                if workoutVM.activeSession != nil {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        viewingTemplatesWhileActive = false
                    }
                } else {
                    workoutVM.startFreeWorkout(context: context)
                    viewingTemplatesWhileActive = false
                }
            } label: {
                HStack(spacing: 9) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 15, weight: .black))
                    Text(workoutVM.activeSession == nil ? "Démarrer une séance libre" : "Continuer ma séance")
                        .font(.headline.weight(.heavy))
                }
                .foregroundStyle(Color.black)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(AppTheme.accentGradient, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.35), lineWidth: 1)
                )
                .shadow(color: AppTheme.accent.opacity(0.42), radius: 14, x: 0, y: 6)
            }
            .buttonStyle(IronPressButtonStyle())
        }
        .ironCard(elevated: true, cornerRadius: 22, padding: 18, glowColor: AppTheme.accent)
    }

    private func featureChip(icon: String, label: String, tint: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(tint)
            Text(label)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(AppTheme.textPrimary.opacity(0.92))
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(tint.opacity(0.12), in: Capsule())
        .overlay(Capsule().strokeBorder(tint.opacity(0.32), lineWidth: 0.8))
    }

    // MARK: - Programs & Splits Section

    private var programsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Programmes & Splits")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary)

                Spacer()

                Text("\(templates.count)")
                    .font(.caption.weight(.bold).monospaced())
                    .foregroundStyle(AppTheme.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(AppTheme.surfaceElevated, in: Capsule())

                Button {
                    HapticManager.tap()
                    showCreateTemplate = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.caption2.weight(.bold))
                        Text("Créer")
                            .font(.caption.weight(.bold))
                    }
                    .foregroundStyle(AppTheme.accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(AppTheme.accent.opacity(0.14), in: Capsule())
                }
                .buttonStyle(.plain)
            }

            if templates.isEmpty {
                emptyTemplatesCard
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(templates) { template in
                        templateCard(template)
                    }
                }
            }
        }
    }

    private var emptyTemplatesCard: some View {
        VStack(spacing: 10) {
            Image(systemName: "list.bullet.clipboard")
                .font(.system(size: 36))
                .foregroundStyle(AppTheme.accent.opacity(0.8))

            Text("Aucun programme enregistré")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(AppTheme.textPrimary)

            Text("Crée tes routines Push / Pull / Legs ou personnalisées pour démarrer en 1 tap.")
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)

            Button {
                HapticManager.tap()
                showCreateTemplate = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "plus")
                    Text("Nouveau programme")
                }
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Color.black)
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(AppTheme.accent, in: Capsule())
            }
            .buttonStyle(.plain)
            .padding(.top, 2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .padding(.horizontal, 16)
        .ironCard()
    }

    private func templateCard(_ template: WorkoutTemplate) -> some View {
        let accentColor = Color(hex: template.colorHex)
        let sorted = template.sortedExercises

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 10) {
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [accentColor, accentColor.opacity(0.4)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 4.5, height: 40)
                    .shadow(color: accentColor.opacity(0.7), radius: 6)

                VStack(alignment: .leading, spacing: 3) {
                    Text(template.name)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(AppTheme.textPrimary)

                    HStack(spacing: 8) {
                        Text("\(sorted.count) exercice\(sorted.count > 1 ? "s" : "")")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(accentColor)

                        if let lastUsed = template.lastUsedAt {
                            Text("· \(lastUsed.formatted(.relative(presentation: .named)))")
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                        } else {
                            Text("· Jamais lancé")
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary.opacity(0.75))
                        }
                    }
                }

                Spacer()

                Menu {
                    Button {
                        HapticManager.tap()
                        templateToEdit = template
                    } label: {
                        Label("Modifier", systemImage: "pencil")
                    }

                    Button {
                        duplicateTemplate(template)
                    } label: {
                        Label("Dupliquer", systemImage: "doc.on.doc")
                    }

                    Divider()

                    Button(role: .destructive) {
                        HapticManager.warning()
                        templateToDelete = template
                    } label: {
                        Label("Supprimer", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.system(size: 19))
                        .foregroundStyle(AppTheme.textSecondary)
                        .padding(2)
                }
            }

            if !template.notes.isEmpty {
                Text(template.notes)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                    .lineLimit(2)
            }

            if !sorted.isEmpty {
                VStack(alignment: .leading, spacing: 5) {
                    ForEach(sorted.prefix(4)) { ex in
                        HStack(spacing: 6) {
                            Text("\(ex.defaultSets)×")
                                .font(.caption.weight(.bold).monospaced())
                                .foregroundStyle(accentColor)
                                .frame(width: 28, alignment: .leading)

                            Text(ex.exerciseName)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(AppTheme.textPrimary)
                                .lineLimit(1)

                            Spacer()

                            Text("\(ex.targetReps) reps · \(ex.defaultRestSeconds)s")
                                .font(.caption2)
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                    }

                    if sorted.count > 4 {
                        Text("+ \(sorted.count - 4) autre\(sorted.count - 4 > 1 ? "s" : "") exercice\(sorted.count - 4 > 1 ? "s" : "")")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(AppTheme.textSecondary)
                            .padding(.top, 2)
                    }
                }
                .padding(10)
                .background(AppTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            Button {
                HapticManager.tap()
                if workoutVM.activeSession != nil {
                    pendingTemplateToLaunch = template
                } else {
                    launchTemplate(template)
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "play.fill")
                        .font(.subheadline.weight(.bold))
                    Text("Lancer")
                        .font(.subheadline.weight(.bold))
                }
                .foregroundStyle(Color.black)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(
                    LinearGradient(
                        colors: [accentColor, accentColor.opacity(0.78)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: RoundedRectangle(cornerRadius: 13, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.28), lineWidth: 0.9)
                )
                .shadow(color: accentColor.opacity(0.36), radius: 10, y: 4)
            }
            .buttonStyle(IronPressButtonStyle())
        }
        .ironCard(elevated: false, cornerRadius: 20, padding: 15, glowColor: accentColor)
    }

    private func launchTemplate(_ template: WorkoutTemplate) {
        workoutVM.startWorkout(from: template, context: context)
        workoutVM.isShowingFullWorkout = true
        viewingTemplatesWhileActive = false
        HapticManager.medium()
    }

    private func duplicateTemplate(_ source: WorkoutTemplate) {
        let copy = WorkoutTemplate(
            name: "\(source.name) (copie)",
            notes: source.notes,
            colorHex: source.colorHex,
            createdAt: .now,
            lastUsedAt: nil
        )
        context.insert(copy)

        for ex in source.sortedExercises {
            let exCopy = TemplateExercise(
                exerciseId: ex.exerciseId,
                exerciseName: ex.exerciseName,
                order: ex.order,
                defaultSets: ex.defaultSets,
                defaultRestSeconds: ex.defaultRestSeconds,
                targetReps: ex.targetReps,
                notes: ex.notes
            )
            context.insert(exCopy)
            copy.exercises.append(exCopy)
        }

        try? context.save()
        IronTrackBackupManager.scheduleAutoBackup(context: context)
        HapticManager.success()
    }
}
