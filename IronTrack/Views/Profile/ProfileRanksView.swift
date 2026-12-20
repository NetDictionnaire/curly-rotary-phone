import SwiftUI
import SwiftData

struct ProfileRanksView: View {
    @Query(
        filter: #Predicate<WorkoutSession> { $0.isCompleted },
        sort: \WorkoutSession.startedAt,
        order: .reverse
    )
    private var completedSessions: [WorkoutSession]

    @Query(sort: \Exercise.name)
    private var exercises: [Exercise]

    @State private var profile = UserProfileStore.shared
    @State private var weightText: String = ""
    @State private var heightText: String = ""
    @FocusState private var focusedField: ProfileField?

    private enum ProfileField {
        case weight
        case height
    }

    private struct RankedExerciseItem: Identifiable {
        let exercise: Exercise
        let evaluation: RankEvaluation
        var id: String { exercise.id }
    }

    private var overallEval: RankEvaluation? {
        StrengthStandards.overallRank(
            in: completedSessions,
            bodyweightKg: profile.bodyweightKg,
            sex: profile.sex
        )
    }

    private var muscleRankings: [(muscle: MuscleGroup, eval: RankEvaluation)] {
        StrengthStandards.muscleRanks(
            in: completedSessions,
            bodyweightKg: profile.bodyweightKg,
            sex: profile.sex
        )
    }

    private var rankedExercises: [RankedExerciseItem] {
        exercises.compactMap { exercise in
            guard let eval = StrengthStandards.evaluateExerciseBest(
                exercise: exercise,
                in: completedSessions,
                bodyweightKg: profile.bodyweightKg,
                sex: profile.sex
            ) else {
                return nil
            }
            return RankedExerciseItem(exercise: exercise, evaluation: eval)
        }
        .sorted { $0.evaluation.overallProgress > $1.evaluation.overallProgress }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        overallRankHeroCard
                        profileInfoCard
                        muscleRanksCard
                        exerciseRankingsCard
                    }
                    .padding(16)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle("Profil & Rangs")
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbarBackground(AppTheme.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("OK") {
                        commitTextFields()
                        focusedField = nil
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(AppTheme.accent)
                }
            }
            .onAppear {
                syncTextFieldsFromProfile()
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Overall Rank Hero

    private var overallRankHeroCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("RANG GLOBAL")
                        .font(.caption.weight(.bold))
                        .tracking(0.8)
                        .foregroundStyle(AppTheme.textSecondary)

                    if let eval = overallEval {
                        Text(eval.rank.titleFR)
                            .font(.title2.weight(.bold))
                            .foregroundStyle(AppTheme.textPrimary)
                    } else {
                        Text("Non classé")
                            .font(.title2.weight(.bold))
                            .foregroundStyle(AppTheme.textPrimary)
                    }
                }

                Spacer()

                if let eval = overallEval {
                    RankBadgeView(evaluation: eval)
                } else {
                    Text("—")
                        .font(.headline.weight(.bold))
                        .foregroundStyle(AppTheme.textSecondary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(AppTheme.surfaceElevated))
                        .overlay(Capsule().stroke(AppTheme.border, lineWidth: 1))
                }
            }

            if let eval = overallEval {
                RankProgressPillBar(evaluation: eval, height: 12, showLabels: true)

                HStack {
                    Text(eval.sourceNote)
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary)
                    Spacer()
                    Text("\(rankedExercises.count) exercice\(rankedExercises.count > 1 ? "s" : "") classé\(rankedExercises.count > 1 ? "s" : "")")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(AppTheme.textSecondary)
                }
            } else {
                Text("Enregistrez au moins une séance complétée pour débloquer votre rang global et vos barèmes Strength Level (E à S+).")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(AppTheme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    (overallEval?.rank.color ?? AppTheme.accent).opacity(0.14),
                                    Color.clear
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke((overallEval?.rank.color ?? AppTheme.border).opacity(overallEval != nil ? 0.45 : 1), lineWidth: 1)
        )
    }

    // MARK: - Profile Form Card

    private var profileInfoCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("MON PROFIL")
                    .font(.caption.weight(.bold))
                    .tracking(0.8)
                    .foregroundStyle(AppTheme.textSecondary)
                Spacer()
                HStack(spacing: 5) {
                    Text("IMC")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(AppTheme.textSecondary)
                    Text(String(format: "%.1f", profile.bmi))
                        .font(.caption.weight(.bold).monospacedDigit())
                        .foregroundStyle(AppTheme.accent)
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Capsule().fill(AppTheme.surfaceElevated))
                .overlay(Capsule().stroke(AppTheme.border, lineWidth: 1))
            }

            // Sex segmented control
            Picker("Sexe", selection: $profile.sex) {
                ForEach(BiologicalSex.allCases) { sex in
                    Text(sex.rawValue).tag(sex)
                }
            }
            .pickerStyle(.segmented)

            // Bodyweight
            HStack(spacing: 12) {
                Label("Poids de corps", systemImage: "scalemass.fill")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.textPrimary)

                Spacer()

                HStack(spacing: 6) {
                    TextField("75", text: $weightText)
                        .keyboardType(.decimalPad)
                        .focused($focusedField, equals: .weight)
                        .multilineTextAlignment(.trailing)
                        .font(.subheadline.weight(.bold).monospacedDigit())
                        .foregroundStyle(AppTheme.textPrimary)
                        .frame(width: 60)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .background(AppTheme.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(AppTheme.border, lineWidth: 1)
                        )
                        .onChange(of: weightText) { _, newValue in
                            let normalized = newValue.replacingOccurrences(of: ",", with: ".")
                            if let parsed = Double(normalized), parsed >= 30, parsed <= 250 {
                                profile.bodyweightKg = parsed
                            }
                        }

                    Text("kg")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }

            Divider().overlay(AppTheme.border)

            // Height
            HStack(spacing: 12) {
                Label("Taille", systemImage: "ruler.fill")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.textPrimary)

                Spacer()

                HStack(spacing: 6) {
                    TextField("178", text: $heightText)
                        .keyboardType(.numberPad)
                        .focused($focusedField, equals: .height)
                        .multilineTextAlignment(.trailing)
                        .font(.subheadline.weight(.bold).monospacedDigit())
                        .foregroundStyle(AppTheme.textPrimary)
                        .frame(width: 60)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .background(AppTheme.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(AppTheme.border, lineWidth: 1)
                        )
                        .onChange(of: heightText) { _, newValue in
                            let normalized = newValue.replacingOccurrences(of: ",", with: ".")
                            if let parsed = Double(normalized), parsed >= 120, parsed <= 230 {
                                profile.heightCm = parsed
                            }
                        }

                    Text("cm")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }

            Divider().overlay(AppTheme.border)

            // Age
            Stepper(value: $profile.age, in: 13...99) {
                HStack {
                    Label("Âge", systemImage: "calendar")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.textPrimary)
                    Spacer()
                    Text("\(profile.age) ans")
                        .font(.subheadline.weight(.bold).monospacedDigit())
                        .foregroundStyle(AppTheme.textPrimary)
                }
            }
            .tint(AppTheme.accent)
        }
        .padding(16)
        .background(AppTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(AppTheme.border, lineWidth: 1)
        )
    }

    // MARK: - Muscle Group Ranks

    private var muscleRanksCard: some View {
        let rankMap = Dictionary(uniqueKeysWithValues: muscleRankings.map { ($0.muscle, $0.eval) })

        return VStack(alignment: .leading, spacing: 14) {
            Text("RANGS PAR GROUPE MUSCULAIRE")
                .font(.caption.weight(.bold))
                .tracking(0.8)
                .foregroundStyle(AppTheme.textSecondary)

            ForEach(MuscleGroup.allCases) { muscle in
                let muscleColor = AppTheme.muscleColor(for: muscle)

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Circle()
                            .fill(muscleColor)
                            .frame(width: 8, height: 8)

                        Text(muscle.rawValue)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.textPrimary)

                        Spacer()

                        if let eval = rankMap[muscle] {
                            RankBadgeView(evaluation: eval, compact: true)
                        } else {
                            Text("—")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                    }

                    if let eval = rankMap[muscle] {
                        RankProgressPillBar(evaluation: eval, height: 8, showLabels: false)
                    } else {
                        Capsule()
                            .fill(AppTheme.surfaceElevated)
                            .frame(height: 8)
                            .overlay(Capsule().stroke(AppTheme.border, lineWidth: 0.75))
                    }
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
    }

    // MARK: - Exercise Rankings List

    private var exerciseRankingsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("CLASSEMENT DES EXERCICES")
                    .font(.caption.weight(.bold))
                    .tracking(0.8)
                    .foregroundStyle(AppTheme.textSecondary)
                Spacer()
                Text("\(rankedExercises.count)")
                    .font(.caption.weight(.bold).monospacedDigit())
                    .foregroundStyle(AppTheme.accent)
            }

            if rankedExercises.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "trophy")
                        .font(.title2)
                        .foregroundStyle(AppTheme.textSecondary)
                    Text("Aucun exercice classé pour l'instant.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
            } else {
                ForEach(rankedExercises) { item in
                    NavigationLink {
                        ExerciseDetailView(exercise: item.exercise)
                    } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 10) {
                                Circle()
                                    .fill(AppTheme.muscleColor(for: item.exercise.primaryMuscle))
                                    .frame(width: 8, height: 8)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.exercise.name)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(AppTheme.textPrimary)
                                        .lineLimit(1)

                                    Text(item.evaluation.sourceNote)
                                        .font(.caption2)
                                        .foregroundStyle(item.evaluation.isEstimated ? AppTheme.warning : AppTheme.textSecondary)
                                        .lineLimit(1)
                                }

                                Spacer(minLength: 6)

                                RankBadgeView(evaluation: item.evaluation, compact: true)
                            }

                            HStack(spacing: 12) {
                                Text("1RM \(StatsCalculator.formatWeight(item.evaluation.estimated1RM)) kg")
                                    .font(.caption.weight(.semibold).monospacedDigit())
                                    .foregroundStyle(AppTheme.textPrimary)

                                Text(String(format: "%.2f × PDC", item.evaluation.bodyweightRatio))
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(AppTheme.accentSecondary)

                                Spacer()

                                Image(systemName: "chevron.right")
                                    .font(.caption2)
                                    .foregroundStyle(AppTheme.textSecondary.opacity(0.6))
                            }

                            RankProgressPillBar(evaluation: item.evaluation, height: 7, showLabels: false)
                        }
                        .padding(12)
                        .background(AppTheme.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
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
    }

    // MARK: - Helpers

    private func syncTextFieldsFromProfile() {
        weightText = StatsCalculator.formatWeight(profile.bodyweightKg)
        heightText = StatsCalculator.formatWeight(profile.heightCm)
    }

    private func commitTextFields() {
        let normalizedWeight = weightText.replacingOccurrences(of: ",", with: ".")
        if let parsed = Double(normalizedWeight) {
            profile.bodyweightKg = parsed
        }
        let normalizedHeight = heightText.replacingOccurrences(of: ",", with: ".")
        if let parsed = Double(normalizedHeight) {
            profile.heightCm = parsed
        }
        syncTextFieldsFromProfile()
    }
}
