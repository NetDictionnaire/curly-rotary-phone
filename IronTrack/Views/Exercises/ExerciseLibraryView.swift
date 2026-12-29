import SwiftUI
import SwiftData

struct ExerciseLibraryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @Query(
        filter: #Predicate<WorkoutSession> { $0.isCompleted },
        sort: \WorkoutSession.startedAt,
        order: .reverse
    )
    private var completedSessions: [WorkoutSession]

    @State private var profile = UserProfileStore.shared
    @State private var searchText: String = ""
    @State private var selectedMuscle: MuscleGroup? = nil
    @State private var selectedEquipment: Equipment? = nil
    @State private var onlyTrending: Bool = false
    @State private var isShowingCreateSheet: Bool = false
    @State private var exerciseToDelete: Exercise? = nil

    private var filteredExercises: [Exercise] {
        let chipFiltered = exercises.filter { exercise in
            if onlyTrending && !exercise.isTrending {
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

        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return chipFiltered
        }

        return ExerciseSearch.filterAndSort(
            chipFiltered,
            query: trimmed,
            aliasesProvider: ExerciseCatalog.aliases(for:)
        )
    }

    private var hasActiveFilters: Bool {
        selectedMuscle != nil || selectedEquipment != nil || onlyTrending || !searchText.isEmpty
    }

    private func buildRankMap() -> [String: RankEvaluation] {
        guard !completedSessions.isEmpty else { return [:] }
        var trainedIds = Set<String>()
        for session in completedSessions {
            for ex in session.exercises where ex.sets.contains(where: { $0.isCompleted && $0.weight > 0 && $0.reps > 0 }) {
                trainedIds.insert(ex.exerciseId)
            }
        }
        guard !trainedIds.isEmpty else { return [:] }

        var map: [String: RankEvaluation] = [:]
        map.reserveCapacity(trainedIds.count)
        for exercise in exercises where trainedIds.contains(exercise.id) {
            if let eval = StrengthStandards.evaluateExerciseBest(
                exercise: exercise,
                in: completedSessions,
                bodyweightKg: profile.bodyweightKg,
                sex: profile.sex
            ) {
                map[exercise.id] = eval
            }
        }
        return map
    }

    var body: some View {
        NavigationStack {
            ZStack {
                IronAmbientBackground(primaryGlow: AppTheme.accentSecondary, secondaryGlow: AppTheme.accentPurple)

                VStack(spacing: 0) {
                    searchAndFiltersHeader

                    if filteredExercises.isEmpty {
                        emptyStateView
                    } else {
                        let rankMap = buildRankMap()
                        List {
                            ForEach(filteredExercises) { exercise in
                                NavigationLink {
                                    ExerciseDetailView(exercise: exercise)
                                } label: {
                                    ExerciseRowView(exercise: exercise, evaluation: rankMap[exercise.id])
                                }
                                .simultaneousGesture(TapGesture().onEnded {
                                    HapticManager.light()
                                })
                                .listRowBackground(AppTheme.background)
                                .listRowSeparatorTint(AppTheme.border)
                                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    if exercise.isCustom {
                                        Button(role: .destructive) {
                                            HapticManager.warning()
                                            exerciseToDelete = exercise
                                        } label: {
                                            Label("Supprimer", systemImage: "trash")
                                        }
                                    }
                                }
                            }
                        }
                        .listStyle(.plain)
                        .scrollContentBackground(.hidden)
                        .background(AppTheme.background)
                    }
                }
            }
            .navigationTitle("Exercices")
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbarBackground(AppTheme.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    countBadge
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        HapticManager.tap()
                        isShowingCreateSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(AppTheme.accent)
                    }
                    .accessibilityLabel("Créer un exercice")
                }
            }
            .sheet(isPresented: $isShowingCreateSheet) {
                CreateExerciseSheet()
            }
            .confirmationDialog(
                "Supprimer cet exercice personnalisé ?",
                isPresented: Binding(
                    get: { exerciseToDelete != nil },
                    set: { if !$0 { exerciseToDelete = nil } }
                ),
                titleVisibility: .visible
            ) {
                if let target = exerciseToDelete {
                    Button("Supprimer \"\(target.name)\"", role: .destructive) {
                        HapticManager.warning()
                        modelContext.delete(target)
                        try? modelContext.save()
                        IronTrackBackupManager.scheduleAutoBackup(context: modelContext)
                        exerciseToDelete = nil
                    }
                }
                Button("Annuler", role: .cancel) {
                    HapticManager.light()
                    exerciseToDelete = nil
                }
            } message: {
                Text("Les séances déjà enregistrées ne seront pas supprimées.")
            }
        }
        .preferredColorScheme(.dark)
    }

    private var countBadge: some View {
        HStack(spacing: 5) {
            Text("\(filteredExercises.count)")
                .font(.caption.weight(.bold).monospacedDigit())
                .foregroundStyle(AppTheme.accent)
            Text(filteredExercises.count > 1 ? "exercices" : "exercice")
                .font(.caption.weight(.medium))
                .foregroundStyle(AppTheme.textSecondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(AppTheme.surfaceElevated)
        .clipShape(Capsule())
        .overlay(
            Capsule().stroke(AppTheme.border, lineWidth: 1)
        )
    }

    private var searchAndFiltersHeader: some View {
        VStack(spacing: 10) {
            // Instant search bar
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(AppTheme.textSecondary)

                TextField("Search EN / FR (ex. bench, développé, squat...)", text: $searchText)
                    .foregroundStyle(AppTheme.textPrimary)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)

                if !searchText.isEmpty {
                    Button {
                        HapticManager.light()
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(AppTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(AppTheme.border, lineWidth: 1)
            )
            .padding(.horizontal, 16)

            // MuscleGroup filter chips
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    filterChip(
                        title: "Tendances",
                        icon: "flame.fill",
                        tint: AppTheme.warning,
                        isSelected: onlyTrending
                    ) {
                        HapticManager.selection()
                        withAnimation(.snappy) {
                            onlyTrending.toggle()
                        }
                    }

                    filterChip(
                        title: "Tous",
                        dotColor: nil,
                        tint: AppTheme.accent,
                        isSelected: selectedMuscle == nil
                    ) {
                        HapticManager.selection()
                        withAnimation(.snappy) {
                            selectedMuscle = nil
                        }
                    }

                    ForEach(MuscleGroup.allCases) { muscle in
                        filterChip(
                            title: muscle.rawValue,
                            dotColor: Color(hex: muscle.colorHex),
                            tint: Color(hex: muscle.colorHex),
                            isSelected: selectedMuscle == muscle
                        ) {
                            HapticManager.selection()
                            withAnimation(.snappy) {
                                selectedMuscle = (selectedMuscle == muscle) ? nil : muscle
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
            }

            // Equipment filter chips
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    equipmentChip(title: "Tous", icon: "square.grid.2x2", isSelected: selectedEquipment == nil) {
                        HapticManager.selection()
                        withAnimation(.snappy) {
                            selectedEquipment = nil
                        }
                    }

                    ForEach(Equipment.allCases) { item in
                        equipmentChip(title: item.rawValue, icon: item.icon, isSelected: selectedEquipment == item) {
                            HapticManager.selection()
                            withAnimation(.snappy) {
                                selectedEquipment = (selectedEquipment == item) ? nil : item
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
        }
        .padding(.vertical, 10)
        .background(AppTheme.background)
    }

    private func filterChip(
        title: String,
        icon: String? = nil,
        dotColor: Color? = nil,
        tint: Color,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let icon {
                    Image(systemName: icon)
                        .font(.caption.weight(.bold))
                } else if let dotColor {
                    Circle()
                        .fill(isSelected ? AppTheme.background : dotColor)
                        .frame(width: 7, height: 7)
                }
                Text(title)
                    .font(.caption.weight(.semibold))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .foregroundStyle(isSelected ? AppTheme.background : AppTheme.textPrimary)
            .background(isSelected ? tint : AppTheme.surface)
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .stroke(isSelected ? tint : AppTheme.border, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func equipmentChip(
        title: String,
        icon: String,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.caption2)
                Text(title)
                    .font(.caption.weight(.medium))
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .foregroundStyle(isSelected ? AppTheme.accentSecondary : AppTheme.textSecondary)
            .background(isSelected ? AppTheme.accentSecondary.opacity(0.16) : AppTheme.surfaceElevated)
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .stroke(isSelected ? AppTheme.accentSecondary.opacity(0.6) : AppTheme.border, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var emptyStateView: some View {
        VStack(spacing: 14) {
            Spacer()
            Image(systemName: "magnifyingglass")
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(AppTheme.textSecondary)
            Text("Aucun exercice trouvé")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)
            Text(hasActiveFilters
                 ? "Essayez de modifier votre recherche ou vos filtres."
                 : "Ajoutez votre premier exercice personnalisé.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            if hasActiveFilters {
                Button("Réinitialiser les filtres") {
                    HapticManager.light()
                    withAnimation(.snappy) {
                        searchText = ""
                        selectedMuscle = nil
                        selectedEquipment = nil
                        onlyTrending = false
                    }
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppTheme.accent)
                .padding(.top, 4)
            }
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
}

private struct ExerciseRowView: View {
    let exercise: Exercise
    let evaluation: RankEvaluation?

    private var muscleColor: Color {
        Color(hex: exercise.primaryMuscle.colorHex)
    }

    private var frenchAliasHint: String? {
        guard !exercise.isCustom else { return nil }
        return ExerciseCatalog.aliases(for: exercise.id).first
    }

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(muscleColor.opacity(0.16))
                    .frame(width: 44, height: 44)
                Circle()
                    .fill(muscleColor)
                    .frame(width: 12, height: 12)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(exercise.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary)
                        .lineLimit(1)

                    if exercise.isTrending {
                        HStack(spacing: 2) {
                            Image(systemName: "flame.fill")
                            Text("Tendance")
                        }
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(AppTheme.warning)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(AppTheme.warning.opacity(0.16))
                        .clipShape(Capsule())
                    }

                    if exercise.isCustom {
                        Text("Perso")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(AppTheme.accentSecondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(AppTheme.accentSecondary.opacity(0.16))
                            .clipShape(Capsule())
                    }
                }

                if let alias = frenchAliasHint {
                    Text(alias)
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary.opacity(0.85))
                        .lineLimit(1)
                }

                HStack(spacing: 8) {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(muscleColor)
                            .frame(width: 6, height: 6)
                        Text(exercise.primaryMuscle.rawValue)
                    }
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.textSecondary)

                    Text("•")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary.opacity(0.5))

                    Label(exercise.equipment.rawValue, systemImage: exercise.equipment.icon)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }

            Spacer(minLength: 4)

            if let evaluation {
                RankBadgeView(evaluation: evaluation, compact: true)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(AppTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(AppTheme.border, lineWidth: 1)
        )
    }
}
