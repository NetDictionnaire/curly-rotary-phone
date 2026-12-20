import SwiftUI
import SwiftData
import Charts

struct ExerciseDetailView: View {
    let exercise: Exercise

    @Query(sort: \WorkoutSession.startedAt, order: .reverse)
    private var allSessions: [WorkoutSession]

    @State private var selectedMetric: ProgressionMetric = .estimated1RM
    @State private var selectedFormula: OneRMFormula = .epley
    @State private var selectedDate: Date? = nil
    @State private var profile = UserProfileStore.shared

    private var rankEvaluation: RankEvaluation? {
        StrengthStandards.evaluateExerciseBest(
            exercise: exercise,
            in: allSessions,
            bodyweightKg: profile.bodyweightKg,
            sex: profile.sex,
            formula: selectedFormula
        )
    }

    private var historyPoints: [StatsCalculator.ExerciseHistoryPoint] {
        StatsCalculator.exerciseHistory(
            for: exercise.id,
            formula: selectedFormula,
            in: allSessions
        )
    }

    private var selectedPoint: StatsCalculator.ExerciseHistoryPoint? {
        guard let selectedDate, !historyPoints.isEmpty else { return nil }
        return historyPoints.min {
            abs($0.date.timeIntervalSince(selectedDate)) < abs($1.date.timeIntervalSince(selectedDate))
        }
    }

    private var bestWeight: Double {
        historyPoints.map(\.maxWeight).max() ?? 0
    }

    private var best1RM: Double {
        historyPoints.map(\.estimated1RM).max() ?? 0
    }

    private var bestSetPoint: StatsCalculator.ExerciseHistoryPoint? {
        historyPoints.max { $0.bestSetScore < $1.bestSetScore }
    }

    private var bestVolume: Double {
        historyPoints.map(\.totalVolume).max() ?? 0
    }

    private var muscleColor: Color {
        Color(hex: exercise.primaryMuscle.colorHex)
    }

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    headerCard

                    if let evaluation = rankEvaluation {
                        strengthRankCard(evaluation)
                    }

                    if historyPoints.isEmpty {
                        emptyHistoryCard
                    } else {
                        prHighlightsGrid
                        progressionChartCard
                        sessionHistorySection
                    }
                }
                .padding(16)
            }
        }
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbarBackground(AppTheme.background, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .preferredColorScheme(.dark)
    }

    // MARK: - Header

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(muscleColor.opacity(0.18))
                        .frame(width: 50, height: 50)
                    Image(systemName: exercise.primaryMuscle.icon)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(muscleColor)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(exercise.name)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(AppTheme.textPrimary)

                    if !exercise.isCustom, let frenchAlias = ExerciseCatalog.aliases(for: exercise.id).first {
                        Text(frenchAlias)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(AppTheme.textSecondary)
                    }

                    HStack(spacing: 8) {
                        if exercise.isTrending {
                            badge(text: "Tendance", icon: "flame.fill", color: AppTheme.warning)
                        }
                        if exercise.isCustom {
                            badge(text: "Perso", icon: "person.fill", color: AppTheme.accentSecondary)
                        }
                        badge(text: exercise.equipment.rawValue, icon: exercise.equipment.icon, color: AppTheme.textSecondary)
                    }
                }
            }

            // Muscles pills
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(muscleColor)
                            .frame(width: 7, height: 7)
                        Text(exercise.primaryMuscle.rawValue)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("Principal")
                            .font(.system(size: 10))
                            .foregroundStyle(muscleColor)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(muscleColor.opacity(0.14))
                    .clipShape(Capsule())

                    ForEach(exercise.secondaryMuscles) { secondary in
                        let secColor = Color(hex: secondary.colorHex)
                        HStack(spacing: 5) {
                            Circle()
                                .fill(secColor)
                                .frame(width: 6, height: 6)
                            Text(secondary.rawValue)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(AppTheme.surfaceElevated)
                        .clipShape(Capsule())
                    }
                }
            }

            if !exercise.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Divider()
                    .overlay(AppTheme.border)

                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "info.circle.fill")
                        .font(.caption)
                        .foregroundStyle(AppTheme.accentSecondary)
                        .padding(.top, 2)
                    Text(exercise.notes)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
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

    private func badge(text: String, icon: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .semibold))
            Text(text)
                .font(.system(size: 11, weight: .semibold))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(color.opacity(0.14))
        .clipShape(Capsule())
    }

    // MARK: - Strength Rank Card

    private func strengthRankCard(_ evaluation: RankEvaluation) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("RANG STRENGTH LEVEL")
                        .font(.caption.weight(.bold))
                        .tracking(0.8)
                        .foregroundStyle(AppTheme.textSecondary)

                    HStack(spacing: 8) {
                        Text(String(format: "%.2f × PDC", evaluation.bodyweightRatio))
                            .font(.subheadline.weight(.bold).monospacedDigit())
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("• 1RM \(StatsCalculator.formatWeight(evaluation.estimated1RM)) kg")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }

                Spacer()

                RankBadgeView(evaluation: evaluation)
            }

            RankProgressPillBar(evaluation: evaluation, height: 10, showLabels: true)

            HStack(spacing: 6) {
                Image(systemName: evaluation.isEstimated ? "waveform.path.ecg" : "checkmark.seal.fill")
                    .font(.caption2)
                    .foregroundStyle(evaluation.isEstimated ? AppTheme.warning : AppTheme.accent)
                Text(evaluation.sourceNote)
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .padding(16)
        .background(AppTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(evaluation.rank.color.opacity(0.4), lineWidth: 1)
        )
    }

    // MARK: - PR Highlight Cards

    private var prHighlightsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            prCard(
                title: "Meilleur poids",
                value: "\(StatsCalculator.formatWeight(bestWeight)) kg",
                icon: "scalemass.fill",
                color: AppTheme.accent
            )
            prCard(
                title: "Meilleur 1RM (\(selectedFormula.rawValue))",
                value: "\(StatsCalculator.formatWeight(best1RM)) kg",
                icon: "trophy.fill",
                color: AppTheme.warning
            )
            prCard(
                title: "Meilleur set",
                value: bestSetPoint.map { "\(StatsCalculator.formatWeight($0.bestSetWeight)) × \($0.bestSetReps)" } ?? "—",
                icon: "star.fill",
                color: AppTheme.accentSecondary
            )
            prCard(
                title: "Volume record",
                value: "\(StatsCalculator.formatWeight(bestVolume)) kg",
                icon: "chart.bar.fill",
                color: muscleColor
            )
        }
    }

    private func prCard(title: String, value: String, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(color)
                Text(title)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                    .lineLimit(1)
            }
            Text(value)
                .font(.headline.weight(.bold).monospacedDigit())
                .foregroundStyle(AppTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(AppTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(AppTheme.border, lineWidth: 1)
        )
    }

    // MARK: - Chart Card

    private var progressionChartCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("PROGRESSION")
                    .font(.caption.weight(.bold))
                    .tracking(0.8)
                    .foregroundStyle(AppTheme.textSecondary)
                Spacer()
                Text("\(historyPoints.count) séance\(historyPoints.count > 1 ? "s" : "")")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(AppTheme.textSecondary)
            }

            // Metric picker
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(ProgressionMetric.allCases) { metric in
                        let isSelected = selectedMetric == metric
                        Button {
                            HapticManager.selection()
                            withAnimation(.snappy) {
                                selectedMetric = metric
                                selectedDate = nil
                            }
                        } label: {
                            Text(metric.rawValue)
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .foregroundStyle(isSelected ? AppTheme.background : AppTheme.textSecondary)
                                .background(isSelected ? AppTheme.accent : AppTheme.surfaceElevated)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Formula picker when 1RM selected
            if selectedMetric == .estimated1RM {
                HStack(spacing: 8) {
                    Text("Formule :")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                    Picker("Formule 1RM", selection: $selectedFormula) {
                        ForEach(OneRMFormula.allCases) { formula in
                            Text(formula.rawValue).tag(formula)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: selectedFormula) { _, _ in
                        HapticManager.selection()
                    }
                }
            }

            // Interactive tooltip header
            if let point = selectedPoint ?? historyPoints.last {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(selectedPoint != nil ? "Point sélectionné" : "Dernière séance")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(AppTheme.accent)
                        Text(point.date.formatted(.dateTime.day().month(.abbreviated).year().locale(Locale(identifier: "fr_FR"))))
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    Spacer()
                    Text(formattedMetricValue(for: point))
                        .font(.title3.weight(.bold).monospacedDigit())
                        .foregroundStyle(AppTheme.textPrimary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(AppTheme.surfaceElevated)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            // Swift Chart
            Chart {
                ForEach(historyPoints) { point in
                    let val = metricValue(for: point)

                    AreaMark(
                        x: .value("Date", point.date),
                        y: .value(selectedMetric.rawValue, val)
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [AppTheme.accent.opacity(0.32), AppTheme.accent.opacity(0.0)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    LineMark(
                        x: .value("Date", point.date),
                        y: .value(selectedMetric.rawValue, val)
                    )
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .foregroundStyle(AppTheme.accent)

                    PointMark(
                        x: .value("Date", point.date),
                        y: .value(selectedMetric.rawValue, val)
                    )
                    .foregroundStyle(selectedPoint?.id == point.id ? AppTheme.textPrimary : AppTheme.accent)
                    .symbolSize(selectedPoint?.id == point.id ? 90 : 42)
                }

                if let selectedPoint {
                    RuleMark(x: .value("Date", selectedPoint.date))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                        .foregroundStyle(AppTheme.accent.opacity(0.6))
                }
            }
            .chartXSelection(value: $selectedDate)
            .chartYScale(domain: yDomain)
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                        .foregroundStyle(AppTheme.border)
                    AxisValueLabel(format: .dateTime.day().month(.abbreviated).locale(Locale(identifier: "fr_FR")))
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { _ in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                        .foregroundStyle(AppTheme.border)
                    AxisValueLabel()
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
            .frame(height: 220)
        }
        .padding(16)
        .background(AppTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(AppTheme.border, lineWidth: 1)
        )
    }

    private var yDomain: ClosedRange<Double> {
        let values = historyPoints.map { metricValue(for: $0) }
        guard let minVal = values.min(), let maxVal = values.max() else {
            return 0...100
        }
        if minVal == maxVal {
            let pad = max(5, minVal * 0.1)
            return max(0, minVal - pad)...(maxVal + pad)
        }
        let span = maxVal - minVal
        return max(0, minVal - span * 0.15)...(maxVal + span * 0.15)
    }

    private func metricValue(for point: StatsCalculator.ExerciseHistoryPoint) -> Double {
        switch selectedMetric {
        case .maxWeight:
            return point.maxWeight
        case .estimated1RM:
            return point.estimated1RM
        case .totalVolume:
            return point.totalVolume
        case .bestSet:
            return point.bestSetScore
        }
    }

    private func formattedMetricValue(for point: StatsCalculator.ExerciseHistoryPoint) -> String {
        switch selectedMetric {
        case .maxWeight:
            return "\(StatsCalculator.formatWeight(point.maxWeight)) kg"
        case .estimated1RM:
            return "\(StatsCalculator.formatWeight(point.estimated1RM)) kg"
        case .totalVolume:
            return "\(StatsCalculator.formatWeight(point.totalVolume)) kg"
        case .bestSet:
            return "\(StatsCalculator.formatWeight(point.bestSetWeight)) kg × \(point.bestSetReps)"
        }
    }

    // MARK: - Empty State

    private var emptyHistoryCard: some View {
        VStack(spacing: 12) {
            Image(systemName: "chart.xyaxis.line")
                .font(.system(size: 38, weight: .light))
                .foregroundStyle(AppTheme.textSecondary)
            Text("Aucune donnée pour l'instant")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)
            Text("Enregistrez une séance avec \(exercise.name) pour débloquer vos graphiques de progression et records personnels.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .padding(.horizontal, 24)
        .background(AppTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(AppTheme.border, lineWidth: 1)
        )
    }

    // MARK: - Session-by-session history

    private var sessionHistorySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("HISTORIQUE DES SÉANCES")
                .font(.caption.weight(.bold))
                .tracking(0.8)
                .foregroundStyle(AppTheme.textSecondary)

            ForEach(Array(historyPoints.reversed())) { point in
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(point.sessionName)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(AppTheme.textPrimary)
                            Text(point.date.formatted(.dateTime.weekday(.wide).day().month(.wide).year().locale(Locale(identifier: "fr_FR"))))
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("\(StatsCalculator.formatWeight(point.totalVolume)) kg")
                                .font(.subheadline.weight(.semibold).monospacedDigit())
                                .foregroundStyle(AppTheme.accent)
                            Text("Volume")
                                .font(.caption2)
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                    }

                    Divider()
                        .overlay(AppTheme.border)

                    ForEach(Array(point.sets.sorted { $0.order < $1.order }.enumerated()), id: \.element.id) { index, set in
                        HStack(spacing: 10) {
                            setTypePill(set.setType, index: index + 1)

                            Text("\(StatsCalculator.formatWeight(set.weight)) kg × \(set.reps)")
                                .font(.subheadline.weight(.semibold).monospacedDigit())
                                .foregroundStyle(AppTheme.textPrimary)

                            if set.isPR {
                                HStack(spacing: 2) {
                                    Image(systemName: "star.fill")
                                    Text("PR")
                                }
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(AppTheme.warning)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(AppTheme.warning.opacity(0.16))
                                .clipShape(Capsule())
                            }

                            Spacer()

                            if let rpe = set.rpe {
                                Text("RPE \(StatsCalculator.formatWeight(rpe))")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(AppTheme.accentSecondary)
                            } else if let rir = set.rir {
                                Text("RIR \(rir)")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(AppTheme.accentSecondary)
                            }

                            Text("1RM \(StatsCalculator.formatWeight(StatsCalculator.estimated1RM(weight: set.weight, reps: set.reps, formula: selectedFormula)))")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                    }
                }
                .padding(14)
                .background(AppTheme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(AppTheme.border, lineWidth: 1)
                )
            }
        }
    }

    private func setTypePill(_ type: SetType, index: Int) -> some View {
        let color = AppTheme.setTypeColor(for: type)

        return HStack(spacing: 3) {
            Text("\(index)")
                .font(.caption2.weight(.bold).monospacedDigit())
            Text(type.shortCode)
                .font(.system(size: 9, weight: .heavy))
        }
        .foregroundStyle(color)
        .frame(width: 34)
        .padding(.vertical, 4)
        .background(color.opacity(0.15))
        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
    }
}
