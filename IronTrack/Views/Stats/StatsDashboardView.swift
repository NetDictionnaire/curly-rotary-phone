import SwiftUI
import SwiftData
import Charts

struct StatsDashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(
        filter: #Predicate<WorkoutSession> { $0.isCompleted },
        sort: \WorkoutSession.startedAt,
        order: .reverse
    )
    private var completedSessions: [WorkoutSession]

    @Query(sort: \MealEntry.date, order: .reverse)
    private var allMeals: [MealEntry]

    @Query(sort: \BodyweightLog.date, order: .reverse)
    private var bodyweightLogs: [BodyweightLog]

    @Query(sort: \WeeklyAIReport.createdAt, order: .reverse)
    private var aiReports: [WeeklyAIReport]

    @State private var profile = UserProfileStore.shared
    @State private var displayedMonth: Date = .now
    @State private var selectedWeekOffset: Int = 0 // 0 = cette semaine, 1 = semaine dernière
    @State private var isLoadingDemo: Bool = false
    @State private var selectedDay: Date? = nil
    @State private var navigatedSession: WorkoutSession? = nil
    @State private var isShowingFullHistory: Bool = false

    @State private var isGeneratingReport: Bool = false
    @State private var aiErrorMessage: String? = nil
    @State private var selectedReport: WeeklyAIReport? = nil
    @State private var reportToDelete: WeeklyAIReport? = nil

    private var streak: Int {
        StatsCalculator.currentStreak(in: completedSessions)
    }

    private var weeklyVolumes: [StatsCalculator.MuscleWeeklyVolume] {
        StatsCalculator.weeklyVolumeByMuscle(in: completedSessions, weeksAgo: selectedWeekOffset)
    }

    private var currentWeekVolume: Double {
        StatsCalculator.weeklyVolumeByMuscle(in: completedSessions, weeksAgo: 0)
            .reduce(0) { $0 + $1.volume }
    }

    private var recentPRs: [StatsCalculator.PersonalRecord] {
        StatsCalculator.recentPRs(in: completedSessions, limit: 10)
    }

    private var totalPRCount: Int {
        completedSessions.reduce(0) { sessionAcc, session in
            sessionAcc + session.exercises.reduce(0) { exAcc, ex in
                exAcc + ex.sets.filter { $0.isCompleted && $0.isPR }.count
            }
        }
    }

    private var monthWorkoutDays: Set<Date> {
        StatsCalculator.workoutDays(in: completedSessions, forMonth: displayedMonth)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                IronAmbientBackground(primaryGlow: AppTheme.accentSecondary, secondaryGlow: AppTheme.accent)

                if completedSessions.isEmpty {
                    emptyStateView
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            kpiGrid
                            weeklyAICoachCard
                            attendanceCalendarCard
                            weeklyVolumeChartCard
                            recentPRsCard
                        }
                        .padding(16)
                    }
                }
            }
            .navigationTitle("Statistiques")
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbarBackground(AppTheme.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .navigationDestination(item: $navigatedSession) { session in
                SessionDetailView(session: session)
            }
            .sheet(isPresented: $isShowingFullHistory) {
                HistoryView()
            }
            .sheet(item: $selectedReport) { report in
                WeeklyAIReportSheet(report: report)
            }
            .confirmationDialog(
                "Supprimer ce bilan IA ?",
                isPresented: Binding(
                    get: { reportToDelete != nil },
                    set: { if !$0 { reportToDelete = nil } }
                ),
                titleVisibility: .visible
            ) {
                if let target = reportToDelete {
                    Button("Supprimer le bilan", role: .destructive) {
                        HapticManager.warning()
                        modelContext.delete(target)
                        try? modelContext.save()
                        IronTrackBackupManager.scheduleAutoBackup(context: modelContext)
                        reportToDelete = nil
                    }
                }
                Button("Annuler", role: .cancel) {
                    HapticManager.light()
                    reportToDelete = nil
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Empty State

    private var emptyStateView: some View {
        VStack(spacing: 18) {
            Spacer()

            ZStack {
                Circle()
                    .fill(AppTheme.accent.opacity(0.14))
                    .frame(width: 84, height: 84)
                Image(systemName: "chart.bar.xaxis")
                    .font(.system(size: 36, weight: .semibold))
                    .foregroundStyle(AppTheme.accent)
            }

            VStack(spacing: 8) {
                Text("Aucune séance terminée")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary)

                Text("Terminez votre première séance pour suivre votre série, votre volume hebdomadaire et vos records personnels.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)
            }

            Button {
                isLoadingDemo = true
                DataSeeder.seedDemoHistory(context: modelContext)
                try? modelContext.save()
                IronTrackBackupManager.scheduleAutoBackup(context: modelContext)
                HapticManager.success()
                isLoadingDemo = false
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                    Text(isLoadingDemo ? "Chargement..." : "Charger des données de démo")
                        .fontWeight(.semibold)
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 13)
                .foregroundStyle(AppTheme.background)
                .background(AppTheme.accent)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .disabled(isLoadingDemo)
            .padding(.top, 6)

            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - KPI Cards

    private var kpiGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            kpiCard(
                title: "Série actuelle",
                value: "\(streak) j",
                subtitle: streak >= 7 ? "\(streak / 7) sem. active\(streak / 7 > 1 ? "s" : "")" : (streak > 1 ? "jours consécutifs" : "jour consécutif"),
                icon: "flame.fill",
                color: AppTheme.warning
            )
            kpiCard(
                title: "Séances totales",
                value: "\(completedSessions.count)",
                subtitle: "terminées",
                icon: "figure.strengthtraining.traditional",
                color: AppTheme.accentSecondary
            )
            kpiCard(
                title: "Volume semaine",
                value: formatCompactVolume(currentWeekVolume),
                subtitle: "kg soulevés",
                icon: "scalemass.fill",
                color: AppTheme.accent
            )
            kpiCard(
                title: "Records (PR)",
                value: "\(totalPRCount)",
                subtitle: "séries record",
                icon: "trophy.fill",
                color: Color(hex: "#FFD60A")
            )
        }
    }

    private func kpiCard(title: String, value: String, subtitle: String, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.textSecondary)
                Spacer()
                Image(systemName: icon)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(color)
            }
            Text(value)
                .font(.title2.weight(.bold).monospacedDigit())
                .foregroundStyle(AppTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(subtitle)
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .padding(14)
        .background(AppTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(AppTheme.border, lineWidth: 1)
        )
    }

    private func formatCompactVolume(_ volume: Double) -> String {
        if volume >= 1000 {
            return String(format: "%.1f t", volume / 1000)
        }
        return "\(StatsCalculator.formatWeight(volume)) kg"
    }

    // MARK: - Weekly AI Coach Card

    private var hasGeminiKey: Bool {
        guard let key = KeychainHelper.getGeminiAPIKey() else { return false }
        return !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var weeklyAICoachCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(AppTheme.accentSecondary.opacity(0.18))
                        .frame(width: 36, height: 36)
                    Image(systemName: "sparkles")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(AppTheme.accentSecondary)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("BILAN IA DE LA SEMAINE")
                        .font(.caption.weight(.bold))
                        .tracking(0.8)
                        .foregroundStyle(AppTheme.textSecondary)
                    Text("Coach Gemini · direct & sans filtre")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary)
                }

                Spacer()

                if hasGeminiKey {
                    Text(profile.geminiModel)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(AppTheme.accentSecondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(AppTheme.accentSecondary.opacity(0.14))
                        .clipShape(Capsule())
                        .lineLimit(1)
                }
            }

            if !hasGeminiKey {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "key.fill")
                        .font(.caption)
                        .foregroundStyle(AppTheme.warning)
                        .padding(.top, 2)
                    Text("Ajoute ta clé API Google Gemini dans **Profil → Coach IA Gemini** pour lancer un bilan hebdomadaire complet (séances, progression, volume et nutrition).")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                .padding(10)
                .background(AppTheme.warning.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            Button {
                HapticManager.tap()
                Task {
                    await runWeeklyCoachAnalysis()
                }
            } label: {
                HStack(spacing: 8) {
                    if isGeneratingReport {
                        ProgressView()
                            .tint(AppTheme.background)
                        Text("Analyse en cours...")
                            .fontWeight(.semibold)
                    } else {
                        Image(systemName: "bolt.fill")
                        Text("Lancer le bilan IA")
                            .fontWeight(.semibold)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .foregroundStyle(AppTheme.background)
                .background(hasGeminiKey ? AppTheme.accent : AppTheme.surfaceElevated)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .disabled(!hasGeminiKey || isGeneratingReport)

            if let aiErrorMessage {
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundStyle(AppTheme.danger)
                    Text(aiErrorMessage)
                        .font(.caption)
                        .foregroundStyle(AppTheme.danger)
                }
            }

            if !aiReports.isEmpty {
                Divider()
                    .overlay(AppTheme.border)

                Text("BILANS SAUVEGARDÉS (\(aiReports.count))")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.6)
                    .foregroundStyle(AppTheme.textSecondary)

                ForEach(aiReports.prefix(5)) { report in
                    HStack(spacing: 10) {
                        Button {
                            HapticManager.light()
                            selectedReport = report
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "doc.text.fill")
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.accentSecondary)
                                    .frame(width: 28, height: 28)
                                    .background(AppTheme.accentSecondary.opacity(0.14))
                                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Bilan du \(report.createdAt.formatted(.dateTime.day().month(.abbreviated).year().locale(Locale(identifier: "fr_FR"))))")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(AppTheme.textPrimary)
                                    Text(report.statsSnapshotSummary)
                                        .font(.caption2)
                                        .foregroundStyle(AppTheme.textSecondary)
                                        .lineLimit(1)
                                }

                                Spacer()

                                Image(systemName: "chevron.right")
                                    .font(.caption2)
                                    .foregroundStyle(AppTheme.textSecondary)
                            }
                        }
                        .buttonStyle(.plain)

                        Button(role: .destructive) {
                            HapticManager.warning()
                            reportToDelete = report
                        } label: {
                            Image(systemName: "trash")
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary.opacity(0.75))
                                .padding(6)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(10)
                    .background(AppTheme.surfaceElevated)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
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

    @MainActor
    private func runWeeklyCoachAnalysis() async {
        guard hasGeminiKey else {
            aiErrorMessage = "Clé API Gemini manquante. Configure-la dans Profil → Coach IA Gemini."
            HapticManager.error()
            return
        }

        isGeneratingReport = true
        aiErrorMessage = nil
        defer { isGeneratingReport = false }

        let now = Date()
        let cal = Calendar.current
        let weekStart = cal.date(byAdding: .day, value: -7, to: now) ?? now
        let prevWeekStart = cal.date(byAdding: .day, value: -14, to: now) ?? weekStart

        let sessionsThisWeek = completedSessions.filter {
            let d = $0.endedAt ?? $0.startedAt
            return d >= weekStart && d <= now
        }
        let sessionsPrevWeek = completedSessions.filter {
            let d = $0.endedAt ?? $0.startedAt
            return d >= prevWeekStart && d < weekStart
        }
        let mealsThisWeek = allMeals.filter {
            $0.date >= weekStart && $0.date <= now
        }

        do {
            let result = try await GeminiService.generateWeeklyCoachReport(
                sessionsThisWeek: sessionsThisWeek,
                sessionsPrevWeek: sessionsPrevWeek,
                mealsThisWeek: mealsThisWeek,
                bodyweightLogs: bodyweightLogs,
                profile: profile
            )

            let report = WeeklyAIReport(
                weekStart: weekStart,
                weekEnd: now,
                createdAt: now,
                modelUsed: profile.geminiModel,
                markdownContent: result.markdown,
                statsSnapshotSummary: result.snapshotSummary
            )
            modelContext.insert(report)
            try? modelContext.save()
            IronTrackBackupManager.scheduleAutoBackup(context: modelContext)
            HapticManager.success()
            selectedReport = report
        } catch {
            aiErrorMessage = error.localizedDescription
            HapticManager.error()
        }
    }

    // MARK: - Attendance Calendar

    private var attendanceCalendarCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("CALENDRIER D'ASSIDUITÉ")
                        .font(.caption.weight(.bold))
                        .tracking(0.8)
                        .foregroundStyle(AppTheme.textSecondary)
                    Text(monthTitle(for: displayedMonth))
                        .font(.headline.weight(.bold))
                        .foregroundStyle(AppTheme.textPrimary)
                }

                Spacer()

                HStack(spacing: 8) {
                    Button {
                        HapticManager.light()
                        shiftMonth(by: -1)
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(AppTheme.textPrimary)
                            .frame(width: 30, height: 30)
                            .background(AppTheme.surfaceElevated)
                            .clipShape(Circle())
                    }

                    Button {
                        HapticManager.light()
                        shiftMonth(by: 1)
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(canGoNextMonth ? AppTheme.textPrimary : AppTheme.textSecondary.opacity(0.4))
                            .frame(width: 30, height: 30)
                            .background(AppTheme.surfaceElevated)
                            .clipShape(Circle())
                    }
                    .disabled(!canGoNextMonth)
                }
            }

            // Weekday headers (Monday first)
            let weekdaySymbols = ["L", "M", "M", "J", "V", "S", "D"]
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 6) {
                ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                    Text(symbol)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(AppTheme.textSecondary)
                        .frame(maxWidth: .infinity)
                }

                ForEach(Array(calendarCells(for: displayedMonth).enumerated()), id: \.offset) { _, cellDate in
                    if let date = cellDate {
                        let dayStart = Calendar.current.startOfDay(for: date)
                        let isWorkoutDay = monthWorkoutDays.contains(dayStart)
                        let isToday = Calendar.current.isDateInToday(date)
                        let isSelected = selectedDay.map { Calendar.current.isDate($0, inSameDayAs: dayStart) } ?? false

                        Text("\(Calendar.current.component(.day, from: date))")
                            .font(.caption.weight(isWorkoutDay || isToday || isSelected ? .bold : .medium).monospacedDigit())
                            .frame(width: 34, height: 34)
                            .foregroundStyle(isWorkoutDay ? AppTheme.background : (isToday || isSelected ? AppTheme.accent : AppTheme.textPrimary))
                            .background(
                                ZStack {
                                    if isWorkoutDay {
                                        Circle()
                                            .fill(AppTheme.accent)
                                            .shadow(color: AppTheme.accent.opacity(0.55), radius: 6)
                                    } else if isToday || isSelected {
                                        Circle()
                                            .fill(AppTheme.surfaceElevated)
                                    }
                                    if isSelected {
                                        Circle()
                                            .stroke(isWorkoutDay ? AppTheme.textPrimary : AppTheme.accent, lineWidth: 2)
                                    } else if isToday && !isWorkoutDay {
                                        Circle()
                                            .stroke(AppTheme.accent, lineWidth: 1.5)
                                    }
                                }
                            )
                            .contentShape(Circle())
                            .onTapGesture(count: 2) {
                                HapticManager.tap()
                                selectedDay = dayStart
                                if let latest = sessions(on: dayStart).first {
                                    navigatedSession = latest
                                }
                            }
                            .onTapGesture(count: 1) {
                                HapticManager.selection()
                                withAnimation(.snappy) {
                                    if isSelected {
                                        selectedDay = nil
                                    } else {
                                        selectedDay = dayStart
                                    }
                                }
                            }
                    } else {
                        Color.clear
                            .frame(width: 34, height: 34)
                    }
                }
            }

            HStack(spacing: 14) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(AppTheme.accent)
                        .frame(width: 8, height: 8)
                    Text("\(monthWorkoutDays.count) jour\(monthWorkoutDays.count > 1 ? "s" : "") actif\(monthWorkoutDays.count > 1 ? "s" : "")")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                HStack(spacing: 6) {
                    Circle()
                        .stroke(AppTheme.accent, lineWidth: 1.5)
                        .frame(width: 8, height: 8)
                    Text("Aujourd'hui")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
                Button {
                    HapticManager.light()
                    isShowingFullHistory = true
                } label: {
                    HStack(spacing: 4) {
                        Text("Tout voir")
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.accent)
                }
                .buttonStyle(.plain)
            }

            if let selectedDay {
                let daySessions = sessions(on: selectedDay)

                Divider()
                    .overlay(AppTheme.border)

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(selectedDayTitle(for: selectedDay))
                            .font(.caption.weight(.bold))
                            .foregroundStyle(AppTheme.textPrimary)
                        Spacer()
                        Text("Double-tap pour ouvrir")
                            .font(.caption2)
                            .foregroundStyle(AppTheme.textSecondary.opacity(0.8))
                    }

                    if daySessions.isEmpty {
                        Text("Aucune séance enregistrée ce jour-là.")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                            .padding(.vertical, 6)
                    } else {
                        ForEach(daySessions) { session in
                            let prCount = session.exercises.reduce(0) { acc, ex in
                                acc + ex.sets.filter { $0.isCompleted && $0.isPR }.count
                            }

                            Button {
                                HapticManager.light()
                                navigatedSession = session
                            } label: {
                                HStack(spacing: 10) {
                                    VStack(alignment: .leading, spacing: 3) {
                                        HStack(spacing: 6) {
                                            Text(session.name)
                                                .font(.subheadline.weight(.bold))
                                                .foregroundStyle(AppTheme.textPrimary)
                                                .lineLimit(1)

                                            if prCount > 0 {
                                                HStack(spacing: 2) {
                                                    Image(systemName: "trophy.fill")
                                                    Text("\(prCount)")
                                                }
                                                .font(.system(size: 10, weight: .bold))
                                                .foregroundStyle(Color(hex: "#FFD60A"))
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(Color(hex: "#FFD60A").opacity(0.16))
                                                .clipShape(Capsule())
                                            }
                                        }

                                        HStack(spacing: 10) {
                                            Label(StatsCalculator.formatDuration(session.durationSeconds), systemImage: "clock")
                                            Label("\(StatsCalculator.formatWeight(session.totalVolume)) kg", systemImage: "scalemass")
                                            Label("\(session.totalSetsCompleted) s.", systemImage: "checkmark.circle")
                                        }
                                        .font(.caption2.monospacedDigit())
                                        .foregroundStyle(AppTheme.textSecondary)
                                    }

                                    Spacer()

                                    Image(systemName: "chevron.right")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(AppTheme.textSecondary)
                                }
                                .padding(10)
                                .background(AppTheme.surfaceElevated)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(AppTheme.border, lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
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

    private var canGoNextMonth: Bool {
        let cal = Calendar.current
        guard let next = cal.date(byAdding: .month, value: 1, to: displayedMonth) else { return false }
        let startOfNext = cal.date(from: cal.dateComponents([.year, .month], from: next)) ?? next
        let startOfCurrent = cal.date(from: cal.dateComponents([.year, .month], from: .now)) ?? .now
        return startOfNext <= startOfCurrent
    }

    private func shiftMonth(by value: Int) {
        if let updated = Calendar.current.date(byAdding: .month, value: value, to: displayedMonth) {
            withAnimation(.snappy) {
                displayedMonth = updated
            }
        }
    }

    private func monthTitle(for date: Date) -> String {
        let formatted = date.formatted(.dateTime.month(.wide).year().locale(Locale(identifier: "fr_FR")))
        return formatted.prefix(1).uppercased() + formatted.dropFirst()
    }

    private func selectedDayTitle(for date: Date) -> String {
        let formatted = date.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(Locale(identifier: "fr_FR")))
        return formatted.prefix(1).uppercased() + formatted.dropFirst()
    }

    private func sessions(on day: Date) -> [WorkoutSession] {
        let calendar = Calendar.current
        return completedSessions.filter { session in
            let sessionDate = session.endedAt ?? session.startedAt
            return calendar.isDate(sessionDate, inSameDayAs: day)
        }
    }

    private func calendarCells(for date: Date) -> [Date?] {
        var cal = Calendar.current
        cal.firstWeekday = 2 // Monday

        guard let monthInterval = cal.dateInterval(of: .month, for: date),
              let dayRange = cal.range(of: .day, in: .month, for: date) else {
            return []
        }

        let firstDay = monthInterval.start
        let weekday = cal.component(.weekday, from: firstDay)
        // Convert Sunday=1...Saturday=7 to Monday=0...Sunday=6
        let leadingEmpty = (weekday + 5) % 7

        var cells: [Date?] = Array(repeating: nil, count: leadingEmpty)
        for day in dayRange {
            if let cellDate = cal.date(byAdding: .day, value: day - 1, to: firstDay) {
                cells.append(cellDate)
            }
        }
        return cells
    }

    // MARK: - Weekly Volume Bar Chart

    private var weeklyVolumeChartCard: some View {
        let hasVolume = weeklyVolumes.contains { $0.volume > 0 }
        let totalSets = weeklyVolumes.reduce(0) { $0 + $1.sets }

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("VOLUME PAR MUSCLE")
                        .font(.caption.weight(.bold))
                        .tracking(0.8)
                        .foregroundStyle(AppTheme.textSecondary)
                    Text("\(totalSets) série\(totalSets > 1 ? "s" : "") complétée\(totalSets > 1 ? "s" : "")")
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(AppTheme.textPrimary)
                }
                Spacer()
            }

            Picker("Semaine", selection: $selectedWeekOffset) {
                Text("Cette semaine").tag(0)
                Text("Semaine dernière").tag(1)
            }
            .pickerStyle(.segmented)
            .onChange(of: selectedWeekOffset) { _, _ in
                HapticManager.selection()
            }

            if !hasVolume {
                VStack(spacing: 8) {
                    Image(systemName: "chart.bar")
                        .font(.title2)
                        .foregroundStyle(AppTheme.textSecondary)
                    Text("Aucun volume enregistré sur cette semaine.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 28)
            } else {
                let maxVolume = max(1, weeklyVolumes.map(\.volume).max() ?? 1)
                Chart(weeklyVolumes) { item in
                    BarMark(
                        x: .value("Volume (kg)", item.volume),
                        y: .value("Muscle", item.muscle.rawValue)
                    )
                    .foregroundStyle(AppTheme.muscleColor(for: item.muscle))
                    .cornerRadius(6)
                    .annotation(position: .trailing, alignment: .leading, spacing: 6) {
                        Text(item.volume > 0
                             ? "\(StatsCalculator.formatWeight(item.volume)) kg · \(item.sets)s"
                             : "0")
                            .font(.system(size: 10, weight: .semibold).monospacedDigit())
                            .foregroundStyle(item.volume > 0 ? AppTheme.textSecondary : AppTheme.textSecondary.opacity(0.5))
                    }
                }
                .chartXScale(domain: 0...(maxVolume * 1.32))
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                            .foregroundStyle(AppTheme.border)
                        AxisValueLabel()
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }
                .chartYAxis {
                    AxisMarks { _ in
                        AxisValueLabel()
                            .foregroundStyle(AppTheme.textPrimary)
                    }
                }
                .frame(height: 230)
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

    // MARK: - Recent PRs List

    private var recentPRsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("DERNIERS RECORDS (PR)")
                    .font(.caption.weight(.bold))
                    .tracking(0.8)
                    .foregroundStyle(AppTheme.textSecondary)
                Spacer()
                Image(systemName: "trophy.fill")
                    .font(.caption)
                    .foregroundStyle(Color(hex: "#FFD60A"))
            }

            if recentPRs.isEmpty {
                Text("Vos prochains records personnels apparaîtront ici.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
                    .padding(.vertical, 10)
            } else {
                ForEach(recentPRs) { pr in
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(Color(hex: "#FFD60A").opacity(0.16))
                                .frame(width: 38, height: 38)
                            Image(systemName: "star.fill")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Color(hex: "#FFD60A"))
                        }

                        VStack(alignment: .leading, spacing: 3) {
                            Text(pr.exerciseName)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(AppTheme.textPrimary)
                                .lineLimit(1)

                            Text(pr.date.formatted(.dateTime.day().month(.abbreviated).year().locale(Locale(identifier: "fr_FR"))))
                                .font(.caption2)
                                .foregroundStyle(AppTheme.textSecondary)
                        }

                        Spacer()

                        VStack(alignment: .trailing, spacing: 3) {
                            Text("\(StatsCalculator.formatWeight(pr.weight)) kg × \(pr.reps)")
                                .font(.subheadline.weight(.bold).monospacedDigit())
                                .foregroundStyle(AppTheme.accent)
                            Text("1RM ~\(StatsCalculator.formatWeight(pr.estimated1RM)) kg")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                    }
                    .padding(10)
                    .background(AppTheme.surfaceElevated)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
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
}

struct WeeklyAIReportSheet: View {
    @Environment(\.dismiss) private var dismiss
    let report: WeeklyAIReport

    private struct MarkdownBlock: Identifiable {
        let id: Int
        let kind: Kind

        enum Kind {
            case heading(level: Int, text: String)
            case bullet(text: String)
            case numbered(prefix: String, text: String)
            case paragraph(text: String)
        }
    }

    private var blocks: [MarkdownBlock] {
        let lines = report.markdownContent.components(separatedBy: .newlines)
        var result: [MarkdownBlock] = []
        var nextId = 0

        for rawLine in lines {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            guard !line.isEmpty else { continue }

            if line.hasPrefix("### ") {
                result.append(MarkdownBlock(id: nextId, kind: .heading(level: 3, text: String(line.dropFirst(4)))))
            } else if line.hasPrefix("## ") {
                result.append(MarkdownBlock(id: nextId, kind: .heading(level: 2, text: String(line.dropFirst(3)))))
            } else if line.hasPrefix("# ") {
                result.append(MarkdownBlock(id: nextId, kind: .heading(level: 1, text: String(line.dropFirst(2)))))
            } else if line.hasPrefix("- ") || line.hasPrefix("* ") {
                result.append(MarkdownBlock(id: nextId, kind: .bullet(text: String(line.dropFirst(2)))))
            } else if let dotRange = line.range(of: #"^\d+\.\s+"#, options: .regularExpression) {
                let prefix = String(line[..<dotRange.upperBound]).trimmingCharacters(in: .whitespaces)
                let body = String(line[dotRange.upperBound...])
                result.append(MarkdownBlock(id: nextId, kind: .numbered(prefix: prefix, text: body)))
            } else {
                result.append(MarkdownBlock(id: nextId, kind: .paragraph(text: line)))
            }
            nextId += 1
        }
        return result
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        // Header metadata card
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                HStack(spacing: 6) {
                                    Image(systemName: "sparkles")
                                        .foregroundStyle(AppTheme.accentSecondary)
                                    Text("Coach IA · Bilan hebdo")
                                        .font(.headline.weight(.bold))
                                        .foregroundStyle(AppTheme.textPrimary)
                                }
                                Spacer()
                                Text(report.modelUsed)
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(AppTheme.accentSecondary)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(AppTheme.accentSecondary.opacity(0.14))
                                    .clipShape(Capsule())
                            }

                            Text(report.createdAt.formatted(.dateTime.weekday(.wide).day().month(.wide).year().hour().minute().locale(Locale(identifier: "fr_FR"))))
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)

                            if !report.statsSnapshotSummary.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                Divider()
                                    .overlay(AppTheme.border)
                                Text(report.statsSnapshotSummary)
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(AppTheme.accent)
                            }
                        }
                        .padding(14)
                        .background(AppTheme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(AppTheme.accentSecondary.opacity(0.35), lineWidth: 1)
                        )

                        // Rendered Markdown critique
                        VStack(alignment: .leading, spacing: 10) {
                            ForEach(blocks) { block in
                                switch block.kind {
                                case .heading(let level, let text):
                                    Text(styledInline(text))
                                        .font(level == 1 ? .title3.weight(.bold) : (level == 2 ? .headline.weight(.bold) : .subheadline.weight(.bold)))
                                        .foregroundStyle(level <= 2 ? AppTheme.accent : AppTheme.textPrimary)
                                        .padding(.top, level <= 2 ? 6 : 2)

                                case .bullet(let text):
                                    HStack(alignment: .top, spacing: 8) {
                                        Circle()
                                            .fill(AppTheme.accent)
                                            .frame(width: 5, height: 5)
                                            .padding(.top, 7)
                                        Text(styledInline(text))
                                            .font(.subheadline)
                                            .foregroundStyle(AppTheme.textPrimary)
                                    }

                                case .numbered(let prefix, let text):
                                    HStack(alignment: .top, spacing: 8) {
                                        Text(prefix)
                                            .font(.subheadline.weight(.bold).monospacedDigit())
                                            .foregroundStyle(AppTheme.accentSecondary)
                                        Text(styledInline(text))
                                            .font(.subheadline)
                                            .foregroundStyle(AppTheme.textPrimary)
                                    }

                                case .paragraph(let text):
                                    Text(styledInline(text))
                                        .font(.subheadline)
                                        .foregroundStyle(AppTheme.textPrimary)
                                }
                            }
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(AppTheme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(AppTheme.border, lineWidth: 1)
                        )
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Bilan IA")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbarBackground(AppTheme.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fermer") {
                        HapticManager.light()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(AppTheme.accent)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func styledInline(_ text: String) -> AttributedString {
        (try? AttributedString(
            markdown: text,
            options: AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        )) ?? AttributedString(text)
    }
}
