import SwiftUI
import SwiftData

struct CreateExerciseSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var name: String = ""
    @State private var primaryMuscle: MuscleGroup = .chest
    @State private var secondaryMuscles: Set<MuscleGroup> = []
    @State private var equipment: Equipment = .barbell
    @State private var notes: String = ""
    @State private var showValidationError: Bool = false

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSave: Bool {
        !trimmedName.isEmpty
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        // Name & main info card
                        VStack(alignment: .leading, spacing: 14) {
                            sectionLabel("Informations générales")

                            VStack(alignment: .leading, spacing: 6) {
                                Text("Nom de l'exercice")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(AppTheme.textSecondary)

                                TextField("Ex. Développé incliné machine", text: $name)
                                    .textInputAutocapitalization(.sentences)
                                    .autocorrectionDisabled(false)
                                    .foregroundStyle(AppTheme.textPrimary)
                                    .padding(12)
                                    .background(AppTheme.surfaceElevated)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .stroke(showValidationError && !canSave ? AppTheme.danger : AppTheme.border, lineWidth: 1)
                                    )

                                if showValidationError && !canSave {
                                    Text("Veuillez saisir un nom d'exercice.")
                                        .font(.caption)
                                        .foregroundStyle(AppTheme.danger)
                                }
                            }

                            Divider()
                                .overlay(AppTheme.border)

                            HStack {
                                Label("Muscle principal", systemImage: primaryMuscle.icon)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(AppTheme.textPrimary)
                                Spacer()
                                Picker("Muscle principal", selection: $primaryMuscle) {
                                    ForEach(MuscleGroup.allCases) { muscle in
                                        Text(muscle.rawValue).tag(muscle)
                                    }
                                }
                                .pickerStyle(.menu)
                                .tint(Color(hex: primaryMuscle.colorHex))
                                .onChange(of: primaryMuscle) { _, newValue in
                                    secondaryMuscles.remove(newValue)
                                }
                            }

                            Divider()
                                .overlay(AppTheme.border)

                            HStack {
                                Label("Équipement", systemImage: equipment.icon)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(AppTheme.textPrimary)
                                Spacer()
                                Picker("Équipement", selection: $equipment) {
                                    ForEach(Equipment.allCases) { item in
                                        Text(item.rawValue).tag(item)
                                    }
                                }
                                .pickerStyle(.menu)
                                .tint(AppTheme.accent)
                            }
                        }
                        .padding(16)
                        .background(AppTheme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(AppTheme.border, lineWidth: 1)
                        )

                        // Secondary muscles multi-select chips
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                sectionLabel("Muscles secondaires")
                                Spacer()
                                if !secondaryMuscles.isEmpty {
                                    Text("\(secondaryMuscles.count) sélectionné\(secondaryMuscles.count > 1 ? "s" : "")")
                                        .font(.caption)
                                        .foregroundStyle(AppTheme.textSecondary)
                                }
                            }

                            LazyVGrid(
                                columns: [GridItem(.adaptive(minimum: 105), spacing: 8)],
                                spacing: 8
                            ) {
                                ForEach(MuscleGroup.allCases.filter { $0 != primaryMuscle }) { muscle in
                                    let isSelected = secondaryMuscles.contains(muscle)
                                    let muscleColor = Color(hex: muscle.colorHex)

                                    Button {
                                        HapticManager.selection()
                                        if isSelected {
                                            secondaryMuscles.remove(muscle)
                                        } else {
                                            secondaryMuscles.insert(muscle)
                                        }
                                    } label: {
                                        HStack(spacing: 6) {
                                            Circle()
                                                .fill(muscleColor)
                                                .frame(width: 8, height: 8)
                                            Text(muscle.rawValue)
                                                .font(.caption.weight(.semibold))
                                                .lineLimit(1)
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 10)
                                        .foregroundStyle(isSelected ? AppTheme.background : AppTheme.textPrimary)
                                        .background(isSelected ? muscleColor : AppTheme.surfaceElevated)
                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .stroke(isSelected ? muscleColor : AppTheme.border, lineWidth: 1)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .padding(16)
                        .background(AppTheme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(AppTheme.border, lineWidth: 1)
                        )

                        // Notes card
                        VStack(alignment: .leading, spacing: 10) {
                            sectionLabel("Notes & conseils techniques")

                            TextField(
                                "Ex. Contrôler la descente 3s, pause en bas, coudes à 45°...",
                                text: $notes,
                                axis: .vertical
                            )
                            .lineLimit(4...8)
                            .foregroundStyle(AppTheme.textPrimary)
                            .padding(12)
                            .background(AppTheme.surfaceElevated)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(AppTheme.border, lineWidth: 1)
                            )
                        }
                        .padding(16)
                        .background(AppTheme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(AppTheme.border, lineWidth: 1)
                        )

                        // Primary CTA button
                        Button(action: saveExercise) {
                            HStack(spacing: 8) {
                                Image(systemName: "plus.circle.fill")
                                Text("Enregistrer l'exercice")
                                    .fontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .foregroundStyle(AppTheme.background)
                            .background(canSave ? AppTheme.accent : AppTheme.surfaceElevated)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .padding(.top, 4)
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Nouvel exercice")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbarBackground(AppTheme.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") {
                        HapticManager.light()
                        dismiss()
                    }
                    .foregroundStyle(AppTheme.textSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Créer") {
                        saveExercise()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(canSave ? AppTheme.accent : AppTheme.textSecondary)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func sectionLabel(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.caption.weight(.bold))
            .tracking(0.8)
            .foregroundStyle(AppTheme.textSecondary)
    }

    private func saveExercise() {
        guard canSave else {
            showValidationError = true
            HapticManager.error()
            return
        }

        let sortedSecondaries = MuscleGroup.allCases.filter { secondaryMuscles.contains($0) && $0 != primaryMuscle }
        let newExercise = Exercise(
            name: trimmedName,
            primaryMuscle: primaryMuscle,
            secondaryMuscles: sortedSecondaries,
            equipment: equipment,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            isCustom: true,
            isTrending: false
        )

        modelContext.insert(newExercise)
        try? modelContext.save()
        IronTrackBackupManager.scheduleAutoBackup(context: modelContext)
        HapticManager.success()
        dismiss()
    }
}
