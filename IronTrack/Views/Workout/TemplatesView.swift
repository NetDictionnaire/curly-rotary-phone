import SwiftData
import SwiftUI

struct TemplatesView: View {
    var onStartWorkout: (() -> Void)? = nil

    @Environment(\.modelContext) private var context
    @Environment(ActiveWorkoutViewModel.self) private var workoutVM
    @Environment(RestTimerService.self) private var restTimer

    @Query(sort: \WorkoutTemplate.createdAt) private var templates: [WorkoutTemplate]

    @State private var showCreateSheet = false
    @State private var templateToEdit: WorkoutTemplate?
    @State private var templateToDelete: WorkoutTemplate?
    @State private var pendingTemplateToLaunch: WorkoutTemplate?

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background
                    .ignoresSafeArea()

                if templates.isEmpty {
                    emptyStateView
                } else {
                    ScrollView {
                        LazyVStack(spacing: 14) {
                            ForEach(templates) { template in
                                templateCard(template)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 10)
                        .padding(.bottom, 110)
                    }
                }
            }
            .navigationTitle("Programmes")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        HapticManager.tap()
                        showCreateSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 22))
                            .foregroundStyle(AppTheme.accent)
                    }
                    .accessibilityLabel("Nouveau programme")
                }
            }
            .sheet(isPresented: $showCreateSheet) {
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

    private var emptyStateView: some View {
        VStack(spacing: 14) {
            Image(systemName: "list.bullet.clipboard")
                .font(.system(size: 46))
                .foregroundStyle(AppTheme.accent.opacity(0.8))

            Text("Aucun programme")
                .font(.title3.weight(.bold))
                .foregroundStyle(AppTheme.textPrimary)

            Text("Crée tes routines Push / Pull / Legs ou personnalisées pour lancer tes séances en un tap.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            Button {
                HapticManager.tap()
                showCreateSheet = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "plus")
                    Text("Nouveau programme")
                }
                .font(.headline.weight(.bold))
                .foregroundStyle(Color.black)
                .padding(.horizontal, 22)
                .padding(.vertical, 12)
                .background(AppTheme.accent, in: Capsule())
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
    }

    private func templateCard(_ template: WorkoutTemplate) -> some View {
        let accentColor = Color(hex: template.colorHex)
        let sorted = template.sortedExercises

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 10) {
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(accentColor)
                    .frame(width: 4, height: 38)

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
                .background(accentColor, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .ironCard(padding: 14)
    }

    private func launchTemplate(_ template: WorkoutTemplate) {
        workoutVM.startWorkout(from: template, context: context)
        workoutVM.isShowingFullWorkout = true
        HapticManager.medium()
        onStartWorkout?()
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

// MARK: - Template Editor Sheet

private struct DraftTemplateExercise: Identifiable {
    let id: UUID
    var exerciseId: String
    var exerciseName: String
    var defaultSets: Int
    var defaultRestSeconds: Int
    var targetReps: String
    var notes: String
}

struct TemplateEditorSheet: View {
    let templateToEdit: WorkoutTemplate?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var name: String = ""
    @State private var notes: String = ""
    @State private var colorHex: String = "#30D158"
    @State private var draftExercises: [DraftTemplateExercise] = []
    @State private var showExercisePicker = false

    private let colorPalette = [
        "#30D158", "#4F8CFF", "#FF9F0A", "#FF453A", "#BF5AF2", "#32ADE6"
    ]
    private let restOptions = [60, 90, 120, 150, 180, 240]

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        TextField("Nom du programme (ex. Push Hypertrophie)", text: $name)
                            .font(.headline)
                            .foregroundStyle(AppTheme.textPrimary)

                        Divider().overlay(AppTheme.border)

                        TextField("Notes ou objectifs (optionnel)", text: $notes, axis: .vertical)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textPrimary)
                            .lineLimit(1...3)

                        Divider().overlay(AppTheme.border)

                        HStack(spacing: 12) {
                            Text("Couleur")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(AppTheme.textSecondary)

                            Spacer()

                            ForEach(colorPalette, id: \.self) { hex in
                                let isSelected = colorHex.uppercased() == hex.uppercased()
                                Button {
                                    colorHex = hex
                                    HapticManager.selection()
                                } label: {
                                    Circle()
                                        .fill(Color(hex: hex))
                                        .frame(width: 26, height: 26)
                                        .overlay(
                                            Circle()
                                                .strokeBorder(.white, lineWidth: isSelected ? 2.5 : 0)
                                        )
                                        .scaleEffect(isSelected ? 1.12 : 1.0)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                    .listRowBackground(AppTheme.surface)
                } header: {
                    Text("Informations")
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Section {
                    if draftExercises.isEmpty {
                        Text("Ajoute des exercices pour construire ton programme.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)
                            .padding(.vertical, 6)
                            .listRowBackground(AppTheme.surface)
                    } else {
                        ForEach($draftExercises) { $item in
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text(item.exerciseName)
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(AppTheme.textPrimary)
                                    Spacer()
                                    Button(role: .destructive) {
                                        HapticManager.warning()
                                        draftExercises.removeAll { $0.id == item.id }
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.caption)
                                            .foregroundStyle(AppTheme.danger)
                                    }
                                    .buttonStyle(.plain)
                                }

                                HStack(spacing: 10) {
                                    Stepper(value: $item.defaultSets, in: 1...12) {
                                        Text("\(item.defaultSets) série\(item.defaultSets > 1 ? "s" : "")")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(AppTheme.textPrimary)
                                    }
                                }

                                HStack(spacing: 10) {
                                    HStack(spacing: 6) {
                                        Text("Reps")
                                            .font(.caption)
                                            .foregroundStyle(AppTheme.textSecondary)
                                        TextField("8-12", text: $item.targetReps)
                                            .font(.caption.weight(.bold).monospaced())
                                            .foregroundStyle(AppTheme.textPrimary)
                                            .multilineTextAlignment(.center)
                                            .frame(width: 64, height: 30)
                                            .background(AppTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: 8))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 8).strokeBorder(AppTheme.border, lineWidth: 1)
                                            )
                                    }

                                    Spacer()

                                    Menu {
                                        ForEach(restOptions, id: \.self) { seconds in
                                            Button {
                                                item.defaultRestSeconds = seconds
                                            } label: {
                                                Label(
                                                    "\(seconds)s",
                                                    systemImage: item.defaultRestSeconds == seconds ? "checkmark" : "timer"
                                                )
                                            }
                                        }
                                    } label: {
                                        HStack(spacing: 4) {
                                            Image(systemName: "timer")
                                                .font(.caption2)
                                            Text("Repos : \(item.defaultRestSeconds)s")
                                                .font(.caption.weight(.semibold))
                                        }
                                        .foregroundStyle(Color(hex: colorHex))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(Color(hex: colorHex).opacity(0.14), in: Capsule())
                                    }
                                }
                            }
                            .padding(.vertical, 4)
                            .listRowBackground(AppTheme.surface)
                        }
                        .onMove { from, to in
                            draftExercises.move(fromOffsets: from, toOffset: to)
                        }
                        .onDelete { offsets in
                            HapticManager.warning()
                            draftExercises.remove(atOffsets: offsets)
                        }
                    }

                    Button {
                        showExercisePicker = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "plus.circle.fill")
                            Text("Ajouter un exercice")
                                .fontWeight(.semibold)
                        }
                        .foregroundStyle(AppTheme.accent)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 4)
                    }
                    .listRowBackground(AppTheme.surface)
                } header: {
                    HStack {
                        Text("Exercices (\(draftExercises.count))")
                            .foregroundStyle(AppTheme.textSecondary)
                        Spacer()
                        if draftExercises.count > 1 {
                            EditButton()
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(AppTheme.accentSecondary)
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.background)
            .navigationTitle(templateToEdit == nil ? "Nouveau programme" : "Modifier le programme")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") {
                        dismiss()
                    }
                    .foregroundStyle(AppTheme.textSecondary)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer") {
                        saveTemplate()
                    }
                    .fontWeight(.bold)
                    .foregroundStyle(canSave ? AppTheme.accent : AppTheme.textSecondary)
                    .disabled(!canSave)
                }
            }
            .sheet(isPresented: $showExercisePicker) {
                ExercisePickerSheet(
                    excludedExerciseIds: Set(draftExercises.map(\.exerciseId))
                ) { exercise in
                    draftExercises.append(
                        DraftTemplateExercise(
                            id: UUID(),
                            exerciseId: exercise.id,
                            exerciseName: exercise.name,
                            defaultSets: 3,
                            defaultRestSeconds: 90,
                            targetReps: "8-12",
                            notes: ""
                        )
                    )
                }
            }
            .onAppear {
                if let templateToEdit {
                    name = templateToEdit.name
                    notes = templateToEdit.notes
                    colorHex = templateToEdit.colorHex
                    draftExercises = templateToEdit.sortedExercises.map {
                        DraftTemplateExercise(
                            id: $0.id,
                            exerciseId: $0.exerciseId,
                            exerciseName: $0.exerciseName,
                            defaultSets: $0.defaultSets,
                            defaultRestSeconds: $0.defaultRestSeconds,
                            targetReps: $0.targetReps,
                            notes: $0.notes
                        )
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func saveTemplate() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }

        let targetTemplate: WorkoutTemplate
        if let templateToEdit {
            targetTemplate = templateToEdit
            targetTemplate.name = trimmedName
            targetTemplate.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
            targetTemplate.colorHex = colorHex

            for existing in targetTemplate.exercises {
                context.delete(existing)
            }
            targetTemplate.exercises.removeAll()
        } else {
            targetTemplate = WorkoutTemplate(
                name: trimmedName,
                notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
                colorHex: colorHex,
                createdAt: .now,
                lastUsedAt: nil
            )
            context.insert(targetTemplate)
        }

        for (index, draft) in draftExercises.enumerated() {
            let te = TemplateExercise(
                exerciseId: draft.exerciseId,
                exerciseName: draft.exerciseName,
                order: index,
                defaultSets: draft.defaultSets,
                defaultRestSeconds: draft.defaultRestSeconds,
                targetReps: draft.targetReps.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "8-12" : draft.targetReps,
                notes: draft.notes
            )
            context.insert(te)
            targetTemplate.exercises.append(te)
        }

        try? context.save()
        IronTrackBackupManager.scheduleAutoBackup(context: context)
        HapticManager.success()
        dismiss()
    }
}
