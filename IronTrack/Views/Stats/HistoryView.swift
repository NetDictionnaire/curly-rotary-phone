import SwiftUI
import SwiftData

struct HistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(
        filter: #Predicate<WorkoutSession> { $0.isCompleted },
        sort: \WorkoutSession.startedAt,
        order: .reverse
    )
    private var completedSessions: [WorkoutSession]

    @State private var sessionToDelete: WorkoutSession? = nil

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()

                if completedSessions.isEmpty {
                    emptyStateView
                } else {
                    List {
                        ForEach(completedSessions) { session in
                            NavigationLink {
                                SessionDetailView(session: session)
                            } label: {
                                HistorySessionCard(session: session)
                            }
                            .simultaneousGesture(TapGesture().onEnded {
                                HapticManager.light()
                            })
                            .listRowBackground(AppTheme.background)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    HapticManager.warning()
                                    sessionToDelete = session
                                } label: {
                                    Label("Supprimer", systemImage: "trash")
                                }
                            }
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                    .background(AppTheme.background)
                }
            }
            .navigationTitle("Historique")
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbarBackground(AppTheme.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .confirmationDialog(
                "Supprimer cette séance ?",
                isPresented: Binding(
                    get: { sessionToDelete != nil },
                    set: { if !$0 { sessionToDelete = nil } }
                ),
                titleVisibility: .visible
            ) {
                if let target = sessionToDelete {
                    Button("Supprimer \"\(target.name)\"", role: .destructive) {
                        HapticManager.warning()
                        modelContext.delete(target)
                        try? modelContext.save()
                        IronTrackBackupManager.scheduleAutoBackup(context: modelContext)
                        sessionToDelete = nil
                    }
                }
                Button("Annuler", role: .cancel) {
                    HapticManager.light()
                    sessionToDelete = nil
                }
            } message: {
                Text("Cette action est définitive et retirera aussi les séries associées de vos statistiques.")
            }
        }
        .preferredColorScheme(.dark)
    }

    private var emptyStateView: some View {
        VStack(spacing: 14) {
            Spacer()
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 42, weight: .light))
                .foregroundStyle(AppTheme.textSecondary)
            Text("Aucune séance enregistrée")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)
            Text("Vos séances terminées apparaîtront ici avec leur résumé complet et vos records.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
}

private struct HistorySessionCard: View {
    let session: WorkoutSession

    private var prCount: Int {
        session.exercises.reduce(0) { acc, ex in
            acc + ex.sets.filter { $0.isCompleted && $0.isPR }.count
        }
    }

    private var previewExercises: [SessionExercise] {
        Array(session.sortedExercises.prefix(4))
    }

    private var remainingCount: Int {
        max(0, session.sortedExercises.count - 4)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(session.name)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(AppTheme.textPrimary)

                    Text(session.startedAt.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).year().hour().minute().locale(Locale(identifier: "fr_FR"))))
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Spacer()

                if prCount > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "trophy.fill")
                        Text("\(prCount) PR")
                    }
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Color(hex: "#FFD60A"))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color(hex: "#FFD60A").opacity(0.16))
                    .clipShape(Capsule())
                }
            }

            // Metrics bar
            HStack(spacing: 14) {
                metricItem(icon: "clock", value: StatsCalculator.formatDuration(session.durationSeconds))
                metricItem(icon: "scalemass", value: "\(StatsCalculator.formatWeight(session.totalVolume)) kg")
                metricItem(icon: "checkmark.circle", value: "\(session.totalSetsCompleted) séries")
            }

            // Exercise summary pills
            if !previewExercises.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(previewExercises) { exercise in
                            HStack(spacing: 5) {
                                Circle()
                                    .fill(Color(hex: exercise.primaryMuscle.colorHex))
                                    .frame(width: 6, height: 6)
                                Text(exercise.exerciseName)
                                    .font(.caption2.weight(.medium))
                                    .foregroundStyle(AppTheme.textSecondary)
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(AppTheme.surfaceElevated)
                            .clipShape(Capsule())
                        }

                        if remainingCount > 0 {
                            Text("+\(remainingCount)")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(AppTheme.textSecondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(AppTheme.surfaceElevated)
                                .clipShape(Capsule())
                        }
                    }
                }
            }
        }
        .padding(14)
        .background(AppTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(AppTheme.border, lineWidth: 1)
        )
    }

    private func metricItem(icon: String, value: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.caption2)
                .foregroundStyle(AppTheme.accent)
            Text(value)
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(AppTheme.textPrimary)
        }
    }
}

struct SessionDetailView: View {
    let session: WorkoutSession

    private var prCount: Int {
        session.exercises.reduce(0) { acc, ex in
            acc + ex.sets.filter { $0.isCompleted && $0.isPR }.count
        }
    }

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    // Summary KPI Card
                    VStack(alignment: .leading, spacing: 12) {
                        Text(session.startedAt.formatted(.dateTime.weekday(.wide).day().month(.wide).year().hour().minute().locale(Locale(identifier: "fr_FR"))))
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)

                        LazyVGrid(
                            columns: [
                                GridItem(.flexible(), spacing: 8),
                                GridItem(.flexible(), spacing: 8)
                            ],
                            spacing: 8
                        ) {
                            summaryTile(title: "Durée", value: StatsCalculator.formatDuration(session.durationSeconds), icon: "clock.fill", color: AppTheme.accentSecondary)
                            summaryTile(title: "Volume total", value: "\(StatsCalculator.formatWeight(session.totalVolume)) kg", icon: "scalemass.fill", color: AppTheme.accent)
                            summaryTile(title: "Séries validées", value: "\(session.totalSetsCompleted)", icon: "checkmark.circle.fill", color: AppTheme.accent)
                            summaryTile(title: "Records (PR)", value: "\(prCount)", icon: "trophy.fill", color: Color(hex: "#FFD60A"))
                        }

                        if !session.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Divider()
                                .overlay(AppTheme.border)
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "note.text")
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.accentSecondary)
                                    .padding(.top, 2)
                                Text(session.notes)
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

                    // Exercises breakdown
                    ForEach(session.sortedExercises) { exercise in
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 10) {
                                Circle()
                                    .fill(Color(hex: exercise.primaryMuscle.colorHex))
                                    .frame(width: 10, height: 10)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(exercise.exerciseName)
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(AppTheme.textPrimary)
                                    Text("\(exercise.primaryMuscle.rawValue) • \(exercise.equipment.rawValue)")
                                        .font(.caption2)
                                        .foregroundStyle(AppTheme.textSecondary)
                                }

                                Spacer()

                                let exVolume = exercise.sets.filter(\.isCompleted).reduce(0) { $0 + $1.volume }
                                Text("\(StatsCalculator.formatWeight(exVolume)) kg")
                                    .font(.caption.weight(.bold).monospacedDigit())
                                    .foregroundStyle(AppTheme.accent)
                            }

                            if !exercise.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                Text(exercise.notes)
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textSecondary)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(AppTheme.surfaceElevated)
                                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            }

                            Divider()
                                .overlay(AppTheme.border)

                            // Column headers
                            HStack {
                                Text("SÉRIE")
                                    .frame(width: 46, alignment: .leading)
                                Text("CHARGE × REPS")
                                Spacer()
                                Text("RPE / RIR")
                            }
                            .font(.system(size: 10, weight: .bold))
                            .tracking(0.5)
                            .foregroundStyle(AppTheme.textSecondary.opacity(0.8))

                            ForEach(Array(exercise.sortedSets.enumerated()), id: \.element.id) { index, set in
                                HStack(spacing: 8) {
                                    setBadge(for: set.setType, index: index + 1)

                                    Text("\(StatsCalculator.formatWeight(set.weight)) kg × \(set.reps)")
                                        .font(.subheadline.weight(.semibold).monospacedDigit())
                                        .foregroundStyle(set.isCompleted ? AppTheme.textPrimary : AppTheme.textSecondary)

                                    if set.isPR && set.isCompleted {
                                        HStack(spacing: 2) {
                                            Image(systemName: "star.fill")
                                            Text("PR")
                                        }
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(Color(hex: "#FFD60A"))
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color(hex: "#FFD60A").opacity(0.16))
                                        .clipShape(Capsule())
                                    }

                                    if !set.isCompleted {
                                        Text("Non validée")
                                            .font(.system(size: 10, weight: .medium))
                                            .foregroundStyle(AppTheme.textSecondary)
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
                                    } else {
                                        Text("—")
                                            .font(.caption)
                                            .foregroundStyle(AppTheme.textSecondary.opacity(0.5))
                                    }
                                }
                                .padding(.vertical, 3)
                            }
                        }
                        .padding(14)
                        .background(AppTheme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(AppTheme.border, lineWidth: 1)
                        )
                    }
                }
                .padding(16)
            }
        }
        .navigationTitle(session.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbarBackground(AppTheme.background, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .preferredColorScheme(.dark)
    }

    private func summaryTile(title: String, value: String, icon: String, color: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(color)
                .frame(width: 28, height: 28)
                .background(color.opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary)
                Text(value)
                    .font(.subheadline.weight(.bold).monospacedDigit())
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .background(AppTheme.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func setBadge(for type: SetType, index: Int) -> some View {
        let color = AppTheme.setTypeColor(for: type)

        return HStack(spacing: 3) {
            Text("\(index)")
                .font(.caption2.weight(.bold).monospacedDigit())
            Text(type.shortCode)
                .font(.system(size: 9, weight: .heavy))
        }
        .foregroundStyle(color)
        .frame(width: 38)
        .padding(.vertical, 4)
        .background(color.opacity(0.15))
        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
    }
}
