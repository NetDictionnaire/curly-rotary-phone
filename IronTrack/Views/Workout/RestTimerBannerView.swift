import SwiftUI

struct RestTimerBannerView: View {
    @Environment(RestTimerService.self) private var timer

    private var timerTint: Color {
        if !timer.isRunning && timer.remainingSeconds > 0 {
            return AppTheme.warning
        }
        if timer.remainingSeconds <= 10 && timer.remainingSeconds > 0 {
            return AppTheme.warning
        }
        return AppTheme.accent
    }

    var body: some View {
        if timer.remainingSeconds > 0 || timer.isRunning {
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .stroke(AppTheme.border, lineWidth: 3.5)
                        Circle()
                            .trim(from: 0, to: CGFloat(min(max(timer.progress, 0), 1)))
                            .stroke(
                                timerTint,
                                style: StrokeStyle(lineWidth: 3.5, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                            .shadow(color: timerTint.opacity(0.75), radius: 4)
                            .animation(.linear(duration: 0.25), value: timer.progress)

                        Image(systemName: timer.isRunning ? "timer" : "pause.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(timerTint)
                    }
                    .frame(width: 36, height: 36)

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text("REPOS")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(timerTint)
                                .tracking(0.8)

                            if !timer.activeExerciseName.isEmpty {
                                Text("· \(timer.activeExerciseName)")
                                    .font(.caption2)
                                    .foregroundStyle(AppTheme.textSecondary)
                                    .lineLimit(1)
                            }
                        }

                        Text(timer.formattedTime)
                            .font(.system(size: 24, weight: .bold, design: .monospaced))
                            .foregroundStyle(AppTheme.textPrimary)
                            .contentTransition(.numericText())
                    }

                    Spacer(minLength: 4)

                    HStack(spacing: 6) {
                        Button {
                            timer.adjust(by: -15)
                        } label: {
                            Text("-15s")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(AppTheme.textPrimary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 7)
                                .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 8))
                        }
                        .buttonStyle(.plain)

                        Button {
                            timer.adjust(by: 15)
                        } label: {
                            Text("+15s")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(AppTheme.textPrimary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 7)
                                .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 8))
                        }
                        .buttonStyle(.plain)

                        Button {
                            if timer.isRunning {
                                timer.pause()
                            } else {
                                timer.resume()
                            }
                        } label: {
                            Image(systemName: timer.isRunning ? "pause.fill" : "play.fill")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Color.black)
                                .frame(width: 32, height: 32)
                                .background(timerTint, in: Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(timer.isRunning ? "Mettre en pause" : "Reprendre")

                        Button {
                            timer.stop()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(AppTheme.textSecondary)
                                .frame(width: 30, height: 30)
                                .background(AppTheme.surface, in: Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Arrêter le minuteur")
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Rectangle()
                            .fill(AppTheme.border.opacity(0.6))
                        Rectangle()
                            .fill(timerTint)
                            .frame(width: geo.size.width * CGFloat(min(max(timer.progress, 0), 1)))
                            .animation(.linear(duration: 0.25), value: timer.progress)
                    }
                }
                .frame(height: 3)
            }
            .background {
                ZStack {
                    Rectangle().fill(.ultraThinMaterial)
                    Color(hex: "#0D1018").opacity(0.72)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(AppTheme.accentBorderGradient(for: timerTint), lineWidth: 1.2)
            )
            .shadow(color: timerTint.opacity(0.24), radius: 18, x: 0, y: 8)
            .shadow(color: .black.opacity(0.5), radius: 12, x: 0, y: 4)
            .padding(.horizontal, 12)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }
}
