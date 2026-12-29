import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct ProfileRanksView: View {
    @Environment(\.modelContext) private var modelContext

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

    // Gemini AI Settings (Keychain-backed)
    @State private var apiKeyInput: String = ""
    @State private var hasSavedKey: Bool = false
    @State private var isRevealingKey: Bool = false
    @State private var isTestingKey: Bool = false
    @State private var customModelText: String = ""
    @State private var isUsingCustomModel: Bool = false
    @State private var keyStatusMessage: String? = nil
    @State private var keyStatusIsSuccess: Bool = false

    // Data Protection & Backup UI State
    @State private var exportDocument: IronTrackBackupDocument?
    @State private var showBackupExporter = false
    @State private var showBackupImporter = false
    @State private var showExternalFolderPicker = false
    @State private var localBackups: [IronTrackLocalBackupInfo] = []
    @State private var externalFolderName: String? = nil
    @State private var backupStatusMessage: String? = nil
    @State private var backupStatusIsSuccess = true
    @State private var lastBackupDisplay: String = "En attente"

    private enum ProfileField {
        case weight
        case height
        case apiKey
        case customModel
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
                IronAmbientBackground(primaryGlow: overallEval?.rank.color ?? AppTheme.accentPurple, secondaryGlow: AppTheme.accentSecondary)

                ScrollView {
                    VStack(spacing: 16) {
                        overallRankHeroCard
                        profileInfoCard
                        backupsAndDataCard
                        geminiCoachSettingsCard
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
                        HapticManager.light()
                        commitTextFields()
                        focusedField = nil
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(AppTheme.accent)
                }
            }
            .onAppear {
                syncTextFieldsFromProfile()
                loadGeminiKeyState()
                refreshBackupInfo()
            }
            .fileExporter(
                isPresented: $showBackupExporter,
                document: exportDocument,
                contentType: .json,
                defaultFilename: IronTrackBackupManager.defaultExportFilename()
            ) { result in
                switch result {
                case .success:
                    backupStatusIsSuccess = true
                    backupStatusMessage = "Sauvegarde exportée avec succès !"
                    HapticManager.success()
                case .failure(let error):
                    backupStatusIsSuccess = false
                    backupStatusMessage = "Export annulé/échoué : \(error.localizedDescription)"
                    HapticManager.error()
                }
            }
            .fileImporter(
                isPresented: $showBackupImporter,
                allowedContentTypes: [.json]
            ) { result in
                handleBackupImport(result)
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Backups & Data Protection Card

    private var backupsAndDataCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "externaldrive.fill.badge.checkmark")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(AppTheme.accent)
                    Text("SAUVEGARDES & PROTECTION")
                        .font(.caption.weight(.bold))
                        .tracking(0.8)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
                Text("Auto-backup actif")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(AppTheme.accent.opacity(0.14))
                    .clipShape(Capsule())
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Stockage isolé : Fichiers → IronTrack → IronTrackData")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                Text("Dernière sauvegarde locale : \(lastBackupDisplay)")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary)
                Text("La clé API Gemini (Keychain) n'est jamais exportée en clair.")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary.opacity(0.85))
            }

            // External auto-mirror folder (e.g. iCloud Drive)
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: externalFolderName != nil ? "icloud.fill" : "icloud.and.arrow.up")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(externalFolderName != nil ? AppTheme.accent : AppTheme.warning)
                    Text(externalFolderName != nil
                         ? "Miroir externe : \(externalFolderName!)"
                         : "Aucun dossier iCloud/Fichiers configuré")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary)
                        .lineLimit(1)
                    Spacer()
                    if externalFolderName != nil {
                        Button("Retirer") {
                            IronTrackBackupManager.clearExternalBackupFolder()
                            refreshBackupInfo()
                            backupStatusIsSuccess = true
                            backupStatusMessage = "Dossier externe retiré (les sauvegardes locales restent actives)."
                            HapticManager.light()
                        }
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(AppTheme.danger)
                    }
                }

                Button {
                    HapticManager.tap()
                    showExternalFolderPicker = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "folder.badge.plus")
                        Text(externalFolderName != nil ? "Changer le dossier auto (iCloud Drive)" : "Activer la sauvegarde auto iCloud Drive")
                            .fontWeight(.semibold)
                    }
                    .font(.caption)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .foregroundStyle(AppTheme.textPrimary)
                    .background(AppTheme.surfaceElevated)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke((externalFolderName != nil ? AppTheme.accent : AppTheme.warning).opacity(0.5), lineWidth: 1)
                    )
                }
            }

            HStack(spacing: 8) {
                Button {
                    HapticManager.tap()
                    if let data = IronTrackBackupManager.exportBackupData(context: modelContext) {
                        exportDocument = IronTrackBackupDocument(data: data)
                        showBackupExporter = true
                    } else {
                        backupStatusIsSuccess = false
                        backupStatusMessage = "Impossible de générer la sauvegarde JSON."
                        HapticManager.error()
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "square.and.arrow.up")
                        Text("Exporter (.json)")
                            .fontWeight(.semibold)
                    }
                    .font(.caption)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .foregroundStyle(AppTheme.background)
                    .background(AppTheme.accent)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }

                Button {
                    HapticManager.tap()
                    showBackupImporter = true
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "square.and.arrow.down")
                        Text("Importer (.json)")
                            .fontWeight(.semibold)
                    }
                    .font(.caption)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .foregroundStyle(AppTheme.textPrimary)
                    .background(AppTheme.surfaceElevated)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(AppTheme.border, lineWidth: 1)
                    )
                }
            }

            Button {
                IronTrackBackupManager.saveAutoBackup(context: modelContext, forceDailyCheck: true)
                refreshBackupInfo()
                backupStatusIsSuccess = true
                backupStatusMessage = "Sauvegarde locale immédiate enregistrée."
                HapticManager.success()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                    Text("Sauvegarder maintenant")
                        .fontWeight(.semibold)
                }
                .font(.caption)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .foregroundStyle(AppTheme.accent)
                .background(AppTheme.accent.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            }

            if let latestDaily = localBackups.first(where: { $0.name.hasPrefix("backup-") }) {
                Button {
                    do {
                        let summary = try IronTrackBackupManager.restoreFromURL(latestDaily.url, context: modelContext)
                        syncTextFieldsFromProfile()
                        refreshBackupInfo()
                        backupStatusIsSuccess = true
                        backupStatusMessage = summary.messageFR
                        HapticManager.success()
                    } catch {
                        backupStatusIsSuccess = false
                        backupStatusMessage = "Échec restauration : \(error.localizedDescription)"
                        HapticManager.error()
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "clock.arrow.circlepath")
                        Text("Restaurer le snapshot du \(latestDaily.date.formatted(date: .abbreviated, time: .shortened))")
                            .lineLimit(1)
                    }
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
                }
            }

            if let msg = backupStatusMessage ?? IronTrackBackupManager.lastRecoveryMessage {
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: backupStatusIsSuccess ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                        .font(.caption)
                    Text(msg)
                        .font(.caption)
                }
                .foregroundStyle(backupStatusIsSuccess ? AppTheme.accent : AppTheme.danger)
            }
        }
        .padding(16)
        .background(AppTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(AppTheme.accent.opacity(0.32), lineWidth: 1)
        )
        .fileImporter(
            isPresented: $showExternalFolderPicker,
            allowedContentTypes: [.folder]
        ) { result in
            handleExternalFolderSelection(result)
        }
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
        .padding(18)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: "#1B2030"), Color(hex: "#0F121A")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(
                        RadialGradient(
                            colors: [(overallEval?.rank.color ?? AppTheme.accent).opacity(0.28), Color.clear],
                            center: .topTrailing,
                            startRadius: 8,
                            endRadius: 200
                        )
                    )
            }
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(
                    AppTheme.accentBorderGradient(for: overallEval?.rank.color ?? AppTheme.accent),
                    lineWidth: 1.25
                )
        )
        .shadow(
            color: (overallEval?.rank.color ?? AppTheme.accent).opacity(0.22),
            radius: 18,
            x: 0,
            y: 8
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
            .onChange(of: profile.sex) { _, _ in
                HapticManager.selection()
            }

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
            .onChange(of: profile.age) { _, _ in
                HapticManager.selection()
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

    // MARK: - Gemini AI Coach Settings (Keychain)

    private var geminiCoachSettingsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(AppTheme.accentSecondary)
                    Text("COACH IA GEMINI")
                        .font(.caption.weight(.bold))
                        .tracking(0.8)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
                HStack(spacing: 4) {
                    Circle()
                        .fill(hasSavedKey ? AppTheme.accent : AppTheme.warning)
                        .frame(width: 6, height: 6)
                    Text(hasSavedKey ? "Keychain OK" : "Non configurée")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(hasSavedKey ? AppTheme.accent : AppTheme.warning)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background((hasSavedKey ? AppTheme.accent : AppTheme.warning).opacity(0.14))
                .clipShape(Capsule())
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Clé API Google Gemini (stockée dans le Keychain iOS)")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)

                HStack(spacing: 8) {
                    Group {
                        if isRevealingKey {
                            TextField("AIza...", text: $apiKeyInput)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                        } else {
                            SecureField("AIza...", text: $apiKeyInput)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                        }
                    }
                    .font(.subheadline.monospaced())
                    .foregroundStyle(AppTheme.textPrimary)
                    .focused($focusedField, equals: .apiKey)

                    Button {
                        HapticManager.light()
                        isRevealingKey.toggle()
                    } label: {
                        Image(systemName: isRevealingKey ? "eye.slash.fill" : "eye.fill")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    .buttonStyle(.plain)
                }
                .padding(10)
                .background(AppTheme.surfaceElevated)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(AppTheme.border, lineWidth: 1)
                )
            }

            // Model picker
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Modèle Gemini")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.textPrimary)
                    Spacer()
                    Picker("Modèle Gemini", selection: Binding(
                        get: {
                            isUsingCustomModel ? "__custom__" : profile.geminiModel
                        },
                        set: { newValue in
                            HapticManager.selection()
                            if newValue == "__custom__" {
                                isUsingCustomModel = true
                                customModelText = profile.geminiModel
                            } else {
                                isUsingCustomModel = false
                                profile.geminiModel = newValue
                            }
                        }
                    )) {
                        ForEach(GeminiService.availableModels, id: \.self) { model in
                            Text(model).tag(model)
                        }
                        Text("Personnalisé...").tag("__custom__")
                    }
                    .pickerStyle(.menu)
                    .tint(AppTheme.accentSecondary)
                }

                if isUsingCustomModel {
                    TextField("Ex. gemini-2.5-flash", text: $customModelText)
                        .font(.caption.monospaced())
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .foregroundStyle(AppTheme.textPrimary)
                        .focused($focusedField, equals: .customModel)
                        .padding(9)
                        .background(AppTheme.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .stroke(AppTheme.border, lineWidth: 1)
                        )
                        .onChange(of: customModelText) { _, newValue in
                            let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                            if !trimmed.isEmpty {
                                profile.geminiModel = trimmed
                            }
                        }
                }
            }

            // Action buttons
            HStack(spacing: 8) {
                Button {
                    saveGeminiKey()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "lock.shield.fill")
                        Text("Enregistrer")
                            .fontWeight(.semibold)
                    }
                    .font(.caption)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .foregroundStyle(AppTheme.background)
                    .background(AppTheme.accent)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }

                Button {
                    Task {
                        await testGeminiKey()
                    }
                } label: {
                    HStack(spacing: 5) {
                        if isTestingKey {
                            ProgressView()
                                .controlSize(.small)
                                .tint(AppTheme.textPrimary)
                        } else {
                            Image(systemName: "checkmark.circle.fill")
                        }
                        Text("Tester la clé")
                            .fontWeight(.semibold)
                    }
                    .font(.caption)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .foregroundStyle(AppTheme.textPrimary)
                    .background(AppTheme.surfaceElevated)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(AppTheme.border, lineWidth: 1)
                    )
                }
                .disabled(isTestingKey)

                if hasSavedKey {
                    Button(role: .destructive) {
                        deleteGeminiKey()
                    } label: {
                        Image(systemName: "trash.fill")
                            .font(.caption)
                            .foregroundStyle(AppTheme.danger)
                            .frame(width: 38, height: 36)
                            .background(AppTheme.danger.opacity(0.14))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
            }

            if let keyStatusMessage {
                HStack(spacing: 6) {
                    Image(systemName: keyStatusIsSuccess ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                        .font(.caption)
                    Text(keyStatusMessage)
                        .font(.caption)
                }
                .foregroundStyle(keyStatusIsSuccess ? AppTheme.accent : AppTheme.danger)
            }
        }
        .padding(16)
        .background(AppTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(AppTheme.accentSecondary.opacity(0.35), lineWidth: 1)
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

                                    if !item.exercise.isCustom, let alias = ExerciseCatalog.aliases(for: item.exercise.id).first {
                                        Text(alias)
                                            .font(.caption2)
                                            .foregroundStyle(AppTheme.textSecondary.opacity(0.85))
                                            .lineLimit(1)
                                    }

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
                    .simultaneousGesture(TapGesture().onEnded {
                        HapticManager.light()
                    })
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

    private func refreshBackupInfo() {
        localBackups = IronTrackBackupManager.listLocalBackups()
        externalFolderName = IronTrackBackupManager.externalBackupFolderName
        if let date = IronTrackBackupManager.lastBackupDate ?? localBackups.first?.date {
            lastBackupDisplay = date.formatted(date: .abbreviated, time: .shortened)
        } else {
            lastBackupDisplay = "Aucune encore"
        }
    }

    private func handleBackupImport(_ result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            do {
                let summary = try IronTrackBackupManager.restoreFromURL(url, context: modelContext)
                syncTextFieldsFromProfile()
                refreshBackupInfo()
                backupStatusIsSuccess = true
                backupStatusMessage = summary.messageFR
                HapticManager.success()
            } catch {
                backupStatusIsSuccess = false
                backupStatusMessage = "Import impossible : \(error.localizedDescription)"
                HapticManager.error()
            }
        case .failure(let error):
            backupStatusIsSuccess = false
            backupStatusMessage = "Import annulé/échoué : \(error.localizedDescription)"
            HapticManager.error()
        }
    }

    private func handleExternalFolderSelection(_ result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            do {
                try IronTrackBackupManager.saveExternalBackupFolder(url: url, context: modelContext)
                refreshBackupInfo()
                backupStatusIsSuccess = true
                backupStatusMessage = "Dossier externe activé : \(url.lastPathComponent). Une sauvegarde complète y a été écrite."
                HapticManager.success()
            } catch {
                backupStatusIsSuccess = false
                backupStatusMessage = "Impossible d'utiliser ce dossier : \(error.localizedDescription)"
                HapticManager.error()
            }
        case .failure(let error):
            backupStatusIsSuccess = false
            backupStatusMessage = "Sélection annulée : \(error.localizedDescription)"
            HapticManager.error()
        }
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

    private func loadGeminiKeyState() {
        let existing = KeychainHelper.getGeminiAPIKey() ?? ""
        hasSavedKey = !existing.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        if apiKeyInput.isEmpty {
            apiKeyInput = existing
        }
        isUsingCustomModel = !GeminiService.availableModels.contains(profile.geminiModel)
        if isUsingCustomModel {
            customModelText = profile.geminiModel
        }
    }

    private func saveGeminiKey() {
        let trimmed = apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            keyStatusIsSuccess = false
            keyStatusMessage = "Colle une clé API valide avant d'enregistrer."
            HapticManager.error()
            return
        }

        if KeychainHelper.saveGeminiAPIKey(trimmed) {
            hasSavedKey = true
            apiKeyInput = trimmed
            keyStatusIsSuccess = true
            keyStatusMessage = "Clé enregistrée de façon sécurisée dans le Keychain."
            focusedField = nil
            HapticManager.success()
        } else {
            keyStatusIsSuccess = false
            keyStatusMessage = "Impossible d'enregistrer la clé dans le Keychain."
            HapticManager.error()
        }
    }

    private func deleteGeminiKey() {
        KeychainHelper.deleteGeminiAPIKey()
        hasSavedKey = false
        apiKeyInput = ""
        keyStatusIsSuccess = false
        keyStatusMessage = "Clé supprimée du Keychain."
        HapticManager.warning()
    }

    @MainActor
    private func testGeminiKey() async {
        let trimmedInput = apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let activeKey = trimmedInput.isEmpty ? (KeychainHelper.getGeminiAPIKey() ?? "") : trimmedInput
        guard !activeKey.isEmpty else {
            keyStatusIsSuccess = false
            keyStatusMessage = "Aucune clé API à tester."
            HapticManager.error()
            return
        }

        isTestingKey = true
        keyStatusMessage = nil
        defer { isTestingKey = false }

        do {
            let ok = try await GeminiService.testAPIKey(activeKey, model: profile.geminiModel)
            if ok {
                keyStatusIsSuccess = true
                keyStatusMessage = "Connexion réussie avec \(profile.geminiModel) !"
                HapticManager.success()
            } else {
                keyStatusIsSuccess = false
                keyStatusMessage = "Réponse inattendue de Gemini."
                HapticManager.error()
            }
        } catch {
            keyStatusIsSuccess = false
            keyStatusMessage = error.localizedDescription
            HapticManager.error()
        }
    }
}
