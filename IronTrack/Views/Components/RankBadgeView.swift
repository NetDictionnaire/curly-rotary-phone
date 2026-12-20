import SwiftUI

struct RankBadgeView: View {
    let evaluation: RankEvaluation
    var compact: Bool = false

    private var rankColor: Color {
        evaluation.rank.color
    }

    var body: some View {
        HStack(spacing: compact ? 3 : 5) {
            Text(evaluation.displayLabel)
                .font(compact ? .system(size: 11, weight: .heavy, design: .rounded) : .system(size: 15, weight: .heavy, design: .rounded))
                .monospacedDigit()

            Image(systemName: evaluation.trend.icon)
                .font(.system(size: compact ? 9 : 11, weight: .bold))
                .foregroundStyle(trendColor)
        }
        .foregroundStyle(rankColor)
        .padding(.horizontal, compact ? 7 : 11)
        .padding(.vertical, compact ? 3 : 6)
        .background(
            Capsule()
                .fill(rankColor.opacity(compact ? 0.14 : 0.18))
        )
        .overlay(
            Capsule()
                .stroke(rankColor.opacity(compact ? 0.45 : 0.65), lineWidth: compact ? 1 : 1.25)
        )
        .shadow(color: compact ? .clear : rankColor.opacity(0.28), radius: 6, y: 1)
    }

    private var trendColor: Color {
        switch evaluation.trend {
        case .up: return AppTheme.accent
        case .down: return AppTheme.danger
        case .flat: return rankColor.opacity(0.8)
        }
    }
}

struct RankProgressPillBar: View {
    let evaluation: RankEvaluation
    var height: CGFloat = 10
    var showLabels: Bool = true

    @State private var animatedProgress: Double = 0

    private var clampedProgress: Double {
        min(max(evaluation.progressInTier, 0), 1)
    }

    private var rankColor: Color {
        evaluation.rank.color
    }

    private var nextColor: Color {
        evaluation.nextRank?.color ?? rankColor
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            GeometryReader { proxy in
                let width = proxy.size.width
                let fillWidth = max(width * animatedProgress, animatedProgress > 0 ? height : 0)

                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(AppTheme.surfaceElevated)
                        .overlay(
                            Capsule()
                                .stroke(AppTheme.border, lineWidth: 0.75)
                        )

                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [rankColor.opacity(0.85), nextColor],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: min(fillWidth, width))
                        .shadow(color: rankColor.opacity(0.45), radius: 4)
                }
            }
            .frame(height: height)

            if showLabels {
                HStack {
                    Text(evaluation.rank.titleFR)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(rankColor)

                    Spacer()

                    if let nextRank = evaluation.nextRank, let nextKg = evaluation.nextThresholdKg {
                        Text("Prochain : \(nextRank.label) (\(StatsCalculator.formatWeight(nextKg)) kg)")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(AppTheme.textSecondary)
                    } else if let nextRank = evaluation.nextRank {
                        Text("Prochain : \(nextRank.label)")
                            .font(.caption2)
                            .foregroundStyle(AppTheme.textSecondary)
                    } else {
                        Text("Rang max atteint")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(rankColor)
                    }
                }
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.7)) {
                animatedProgress = clampedProgress
            }
        }
        .onChange(of: evaluation.progressInTier) { _, newValue in
            withAnimation(.easeOut(duration: 0.45)) {
                animatedProgress = min(max(newValue, 0), 1)
            }
        }
    }
}
