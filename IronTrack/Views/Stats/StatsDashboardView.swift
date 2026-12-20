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

    @State private var displayedMonth: Date = .now
    @State private var selectedWeekOffset: Int = 0 // 0 = cette semaine, 1 = semaine dernière
    @State private var isLoadingDemo: Bool = false
    @State private var selectedDay: Date? = nil
    @State private var navigatedSession: WorkoutSession? = nil
    @State private var isShowingFullHistory: Bool = false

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
                AppTheme.background.ignoresSafeArea()

                if completedSessions.isEmpty {
                    emptyStateView
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            kpiGrid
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
                                selectedDay = dayStart
                                if let latest = sessions(on: dayStart).first {
                                    navigatedSession = latest
                                }
                            }
                            .onTapGesture(count: 1) {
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
