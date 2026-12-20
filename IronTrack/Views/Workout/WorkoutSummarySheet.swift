import SwiftUI

struct WorkoutSummarySheet: View {
    let sessionName: String
    let durationSeconds: TimeInterval
    let totalVolume: Double
    let totalSets: Int
    let deltas: [ExerciseRankDelta]
    let onDismiss: () -> Void

    @State private var appeared = false

    private var prCount: Int {
        deltas.filter(\.isPR).count
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        heroCard

                        if !deltas.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text("Progression des rangs")
                                        .font(.headline.weight(.bold))
                                        .foregroundStyle(AppTheme.textPrimary)

                                    Spacer()

                                    if prCount > 0 {
                                        HStack(spacing: 4) {
                                            Image(systemName: "trophy.fill")
                                                .font(.caption2)
                                            Text("\(prCount) PR")
                                                .font(.caption.weight(.bold))
                                        }
                                        .foregroundStyle(Color(hex: "#FFD60A"))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 4)
                                        .background(Color(hex: "#FFD60A").opacity(0.16), in: Capsule())
                                    }
                                }

                                LazyVStack(spacing: 12) {
                                    ForEach(Array(deltas.enumerated()), id: \.element.id) { index, delta in
                                        SummaryDeltaCard(
                                            delta: delta,
                                            animationDelay: Double(index) * 0.08
                                        )
                                    }
                                }
                            }
                        } else {
                            VStack(spacing: 8) {
                                Image(systemName: "figure.strengthtraining.traditional")
                                    .font(.title2)
                                    .foregroundStyle(AppTheme.textSecondary)
                                Text("Aucun classement calculé")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(AppTheme.textPrimary)
                                Text("Valide au moins une série chargée pour suivre ta progression Strength Level.")
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textSecondary)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 24)
                            .ironCard()
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 100)
                }
            }
            .navigationTitle("Résumé")
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom) {
                Button {
                    onDismiss()
                } label: {
                    Text("Fermer")
                        .font(.headline.weight(.bold))
                        .foregroundStyle(Color.black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(AppTheme.accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .shadow(color: AppTheme.accent.opacity(0.28), radius: 10, x: 0, y: 4)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(AppTheme.background.opacity(0.95))
            }
            .onAppear {
                if prCount > 0 {
                    HapticManager.pr()
                } else {
                    HapticManager.success()
                }
                withAnimation(.spring(response: 0.45, dampingFraction: 0.78)) {
                    appeared = true
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var heroCard: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(AppTheme.accent.opacity(0.18))
                    .frame(width: 68, height: 68)
                    .scaleEffect(appeared ? 1.0 : 0.7)
                Image(systemName: prCount > 0 ? "trophy.fill" : "checkmark.circle.fill")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(prCount > 0 ? Color(hex: "#FFD60A") : AppTheme.accent)
                    .scaleEffect(appeared ? 1.0 : 0.6)
            }

            VStack(spacing: 4) {
                Text("Séance terminée !")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary)

                Text(sessionName)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
            }

            HStack(spacing: 10) {
                summaryKPI(
                    title: "Durée",
                    value: StatsCalculator.formatDuration(durationSeconds),
                    icon: "clock.fill",
                    tint: AppTheme.accent
                )
                summaryKPI(
                    title: "Volume",
                    value: "\(StatsCalculator.formatWeight(totalVolume)) kg",
                    icon: "scalemass.fill",
                    tint: AppTheme.accentSecondary
                )
                summaryKPI(
                    title: "Séries",
                    value: "\(totalSets)",
                    icon: "checkmark.circle.fill",
                    tint: AppTheme.warning
                )
            }
        }
        .ironCard(elevated: true, padding: 18)
    }

    private func summaryKPI(title: String, value: String, icon: String, tint: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption.weight(.bold))
                .foregroundStyle(tint)
            Text(value)
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundStyle(AppTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(title)
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(AppTheme.border, lineWidth: 1)
        )
    }
}

private struct SummaryDeltaCard: View {
    let delta: ExerciseRankDelta
    let animationDelay: Double

    @State private var animatedProgress: Double = 0

    private var rankColor: Color {
        delta.newEval.rank.color
    }

    private var deltaText: String? {
        guard let diff = delta.delta1RM else { return nil }
        if abs(diff) < 0.05 { return "0 kg" }
        let prefix = diff > 0 ? "+" : "-"
        return "\(prefix)\(StatsCalculator.formatWeight(abs(diff))) kg"
    }

    private var deltaColor: Color {
        guard let diff = delta.delta1RM else { return AppTheme.textSecondary }
        if diff > 0.05 { return AppTheme.accent }
        if diff < -0.05 { return AppTheme.danger }
        return AppTheme.textSecondary
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Top row: name + PR pill + rank transition
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(AppTheme.muscleColor(for: delta.primaryMuscle))
                            .frame(width: 8, height: 8)

                        Text(delta.exerciseName)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(AppTheme.textPrimary)
                            .lineLimit(1)

                        if delta.isPR {
                            Text("PR !")
                                .font(.system(size: 10, weight: .black))
                                .foregroundStyle(Color.black)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color(hex: "#FFD60A"), in: Capsule())
                        }
                    }

                    Text("1RM estimé : \(StatsCalculator.formatWeight(delta.new1RM)) kg")
                        .font(.caption.weight(.medium).monospaced())
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Spacer(minLength: 4)

                // oldRank -> newRank inline capsule
                HStack(spacing: 5) {
                    if let prev = delta.previousEval {
                        Text(prev.displayLabel)
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(prev.rank.color)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(prev.rank.color.opacity(0.14), in: Capsule())

                        Image(systemName: "arrow.right")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(AppTheme.textSecondary)
                    }

                    HStack(spacing: 3) {
                        Text(delta.newEval.displayLabel)
                            .font(.caption.weight(.black))
                        Image(systemName: delta.newEval.trend.icon)
                            .font(.system(size: 9, weight: .bold))
                    }
                    .foregroundStyle(rankColor)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(rankColor.opacity(0.18), in: Capsule())
                    .overlay(
                        Capsule()
                            .strokeBorder(rankColor.opacity(0.5), lineWidth: 1)
                    )
                }
            }

            // Animated horizontal pill progress bar
            VStack(alignment: .leading, spacing: 5) {
                GeometryReader { geo in
                    let clamped = min(max(animatedProgress, 0), 1)
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(AppTheme.surfaceElevated)
                            .overlay(
                                Capsule().strokeBorder(AppTheme.border.opacity(0.8), lineWidth: 0.5)
                            )

                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [rankColor.opacity(0.75), rankColor],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: max(clamped > 0 ? 10 : 0, geo.size.width * CGFloat(clamped)))
                            .shadow(color: rankColor.opacity(0.45), radius: 5, x: 0, y: 0)
                    }
                }
                .frame(height: 10)

                HStack {
                    if let next = delta.newEval.nextRank {
                        Text("Prochain : \(next.label) (\(next.titleFR))")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(AppTheme.textSecondary)
                    } else {
                        Text("Rang maximum atteint")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(rankColor)
                    }

                    Spacer()

                    if let deltaText {
                        Text(deltaText)
                            .font(.caption2.weight(.bold).monospaced())
                            .foregroundStyle(deltaColor)
                    }
                }
            }

            if !delta.newEval.sourceNote.isEmpty {
                Text(delta.newEval.sourceNote)
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary.opacity(0.8))
                    .lineLimit(1)
            }
        }
        .ironCard(padding: 13)
        .onAppear {
            let start = delta.previousEval?.progressInTier ?? 0
            animatedProgress = min(max(start, 0), 1)
            let target = min(max(delta.newEval.progressInTier, 0), 1)
            withAnimation(.spring(response: 0.65, dampingFraction: 0.82).delay(animationDelay)) {
                animatedProgress = target
            }
        }
    }
}
