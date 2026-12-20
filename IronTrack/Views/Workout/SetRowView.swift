import SwiftUI

struct SetRowView: View {
    @Bindable var set: WorkoutSet
    let displayIndex: Int
    let previousText: String?
    let previousWeight: Double?
    let previousReps: Int?
    let onToggleComplete: () -> Void
    let onDelete: () -> Void
    let onCommit: () -> Void

    @State private var weightText: String = ""
    @State private var showRepsPicker: Bool = false
    @State private var showIntensitySheet: Bool = false
    @State private var dragOffset: CGFloat = 0
    @State private var isDeleteRevealed: Bool = false

    @FocusState private var isWeightFocused: Bool

    private let revealWidth: CGFloat = 68

    private var badgeColor: Color {
        AppTheme.setTypeColor(for: set.setType)
    }

    private var intensityBadgeText: String? {
        if let rpe = set.rpe {
            return "RPE \(Self.formatRPE(rpe))"
        }
        if let rir = set.rir {
            return "RIR \(rir)"
        }
        return nil
    }

    var body: some View {
        ZStack(alignment: .trailing) {
            // Swipe-to-delete action behind the row
            HStack {
                Spacer()
                Button(role: .destructive) {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                        dragOffset = 0
                        isDeleteRevealed = false
                    }
                    HapticManager.warning()
                    onDelete()
                } label: {
                    Image(systemName: "trash.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: revealWidth, height: 46)
                        .background(AppTheme.danger, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            .opacity(dragOffset < -8 || isDeleteRevealed ? 1 : 0)

            // Main row content
            HStack(spacing: 6) {
                // Set index / type menu
                Menu {
                    ForEach(SetType.allCases) { type in
                        Button {
                            set.setType = type
                            onCommit()
                            HapticManager.selection()
                        } label: {
                            Label(
                                "\(type.rawValue) (\(type.shortCode))",
                                systemImage: set.setType == type ? "checkmark" : "circle"
                            )
                        }
                    }

                    Divider()

                    Button(role: .destructive) {
                        HapticManager.warning()
                        onDelete()
                    } label: {
                        Label("Supprimer la série", systemImage: "trash")
                    }
                } label: {
                    Text(set.setType == .working ? "\(displayIndex)" : set.setType.shortCode)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(set.setType == .working ? AppTheme.textPrimary : badgeColor)
                        .frame(width: 30, height: 34)
                        .background(
                            (set.setType == .working ? AppTheme.surface : badgeColor.opacity(0.18)),
                            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(set.setType == .working ? AppTheme.border : badgeColor.opacity(0.45), lineWidth: 1)
                        )
                }

                // Previous performance column (tap to copy)
                Button {
                    fillFromPreviousIfAvailable()
                } label: {
                    Text(previousText ?? "—")
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                        .foregroundStyle(previousText == nil ? AppTheme.textSecondary.opacity(0.5) : AppTheme.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .frame(width: 68, alignment: .center)
                }
                .buttonStyle(.plain)
                .disabled(previousWeight == nil && previousReps == nil)

                // Weight input
                HStack(spacing: 2) {
                    TextField("0", text: $weightText)
                        .keyboardType(.decimalPad)
                        .focused($isWeightFocused)
                        .font(.system(size: 15, weight: .semibold, design: .monospaced))
                        .foregroundStyle(AppTheme.textPrimary)
                        .multilineTextAlignment(.center)
                        .onChange(of: weightText) { _, newValue in
                            let normalized = newValue.replacingOccurrences(of: ",", with: ".")
                            if normalized.isEmpty {
                                set.weight = 0
                            } else if let parsed = Double(normalized), parsed >= 0 {
                                set.weight = parsed
                            }
                            onCommit()
                        }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 36)
                .background(
                    set.isCompleted ? AppTheme.accent.opacity(0.12) : AppTheme.surface,
                    in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(
                            isWeightFocused ? AppTheme.accentSecondary : (set.isCompleted ? AppTheme.accent.opacity(0.35) : AppTheme.border),
                            lineWidth: 1
                        )
                )

                // Reps wheel picker pill button
                Button {
                    isWeightFocused = false
                    showRepsPicker = true
                    HapticManager.tap()
                } label: {
                    HStack(spacing: 3) {
                        Text(set.reps > 0 ? "\(set.reps)" : "—")
                            .font(.system(size: 15, weight: .semibold, design: .monospaced))
                            .foregroundStyle(set.reps > 0 ? AppTheme.textPrimary : AppTheme.textSecondary)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(AppTheme.textSecondary.opacity(0.7))
                    }
                    .frame(width: 58, height: 36)
                    .background(
                        set.isCompleted ? AppTheme.accent.opacity(0.12) : AppTheme.surface,
                        in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(
                                showRepsPicker ? AppTheme.accentSecondary : (set.isCompleted ? AppTheme.accent.opacity(0.35) : AppTheme.border),
                                lineWidth: 1
                            )
                    )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Choisir le nombre de répétitions")

                // Optional RPE/RIR compact button
                Button {
                    isWeightFocused = false
                    showIntensitySheet = true
                } label: {
                    if let badge = intensityBadgeText {
                        Text(badge)
                            .font(.system(size: 9, weight: .bold, design: .rounded))
                            .foregroundStyle(AppTheme.warning)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .frame(width: 40, height: 36)
                            .background(AppTheme.warning.opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .stroke(AppTheme.warning.opacity(0.4), lineWidth: 1)
                            )
                    } else {
                        Image(systemName: "gauge.medium")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(AppTheme.textSecondary)
                            .frame(width: 34, height: 36)
                            .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .stroke(AppTheme.border, lineWidth: 1)
                            )
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Définir RPE ou RIR")

                // Big thumb-friendly checkmark button
                Button {
                    let wasCompleted = set.isCompleted
                    isWeightFocused = false
                    fillFromPreviousIfEmpty()
                    onToggleComplete()
                    if !wasCompleted {
                        HapticManager.setCompleted()
                    } else {
                        HapticManager.light()
                    }
                } label: {
                    ZStack(alignment: .topTrailing) {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(set.isCompleted ? AppTheme.accent : AppTheme.surfaceElevated)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(set.isCompleted ? AppTheme.accent : AppTheme.border, lineWidth: 1)
                            )
                            .shadow(color: set.isCompleted ? AppTheme.accent.opacity(0.4) : .clear, radius: 6, x: 0, y: 2)

                        Image(systemName: "checkmark")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(set.isCompleted ? Color.black : AppTheme.textSecondary.opacity(0.65))
                            .frame(maxWidth: .infinity, maxHeight: .infinity)

                        if set.isPR && set.isCompleted {
                            Image(systemName: "star.fill")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(Color(hex: "#FFD60A"))
                                .offset(x: -3, y: 3)
                        }
                    }
                    .frame(width: 40, height: 38)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(set.isCompleted ? "Série validée" : "Valider la série")
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 5)
            .background(
                set.isCompleted ? AppTheme.accent.opacity(0.08) : Color.clear,
                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
            )
            .offset(x: dragOffset)
            .simultaneousGesture(
                DragGesture(minimumDistance: 16)
                    .onChanged { value in
                        guard abs(value.translation.width) > abs(value.translation.height) * 1.4 else { return }
                        let base: CGFloat = isDeleteRevealed ? -revealWidth : 0
                        let next = base + value.translation.width
                        dragOffset = min(0, max(-revealWidth - 16, next))
                    }
                    .onEnded { _ in
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                            if dragOffset < -revealWidth * 0.45 {
                                dragOffset = -revealWidth
                                isDeleteRevealed = true
                            } else {
                                dragOffset = 0
                                isDeleteRevealed = false
                            }
                        }
                    }
            )
            .onTapGesture {
                if isDeleteRevealed {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                        dragOffset = 0
                        isDeleteRevealed = false
                    }
                }
            }
        }
        .onAppear {
            syncTextFromModel()
        }
        .onChange(of: set.weight) { _, newValue in
            guard !isWeightFocused else { return }
            weightText = newValue > 0 ? StatsCalculator.formatWeight(newValue) : ""
        }
        .sheet(isPresented: $showRepsPicker) {
            RepsWheelPickerSheet(
                reps: $set.reps,
                suggestedReps: previousReps
            ) {
                onCommit()
            }
            .presentationDetents([.height(360)])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showIntensitySheet) {
            IntensityPickerSheet(rpe: $set.rpe, rir: $set.rir) {
                onCommit()
            }
            .presentationDetents([.height(290)])
            .presentationDragIndicator(.visible)
        }
    }

    private func syncTextFromModel() {
        weightText = set.weight > 0 ? StatsCalculator.formatWeight(set.weight) : ""
    }

    private func fillFromPreviousIfAvailable() {
        var didChange = false
        if let prevW = previousWeight, prevW > 0 {
            set.weight = prevW
            weightText = StatsCalculator.formatWeight(prevW)
            didChange = true
        }
        if let prevR = previousReps, prevR > 0 {
            set.reps = prevR
            didChange = true
        }
        if didChange {
            onCommit()
            HapticManager.light()
        }
    }

    private func fillFromPreviousIfEmpty() {
        var didChange = false
        if set.weight == 0, let prevW = previousWeight, prevW > 0 {
            set.weight = prevW
            weightText = StatsCalculator.formatWeight(prevW)
            didChange = true
        }
        if set.reps == 0, let prevR = previousReps, prevR > 0 {
            set.reps = prevR
            didChange = true
        }
        if didChange {
            onCommit()
        }
    }

    private static func formatRPE(_ value: Double) -> String {
        if value.truncatingRemainder(dividingBy: 1) == 0 {
            return String(format: "%.0f", value)
        }
        return String(format: "%.1f", value)
    }
}

private struct IntensityPickerSheet: View {
    @Binding var rpe: Double?
    @Binding var rir: Int?
    let onSave: () -> Void

    @Environment(\.dismiss) private var dismiss

    private let rpeOptions: [Double] = [6.0, 6.5, 7.0, 7.5, 8.0, 8.5, 9.0, 9.5, 10.0]
    private let rirOptions: [Int] = [0, 1, 2, 3, 4, 5]

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("RPE (effort perçu)")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.textPrimary)
                        Spacer()
                        if rpe != nil {
                            Button("Effacer") {
                                rpe = nil
                                onSave()
                            }
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.danger)
                        }
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(rpeOptions, id: \.self) { value in
                                let isSelected = rpe == value
                                Button {
                                    rpe = isSelected ? nil : value
                                    if rpe != nil { rir = nil }
                                    onSave()
                                    HapticManager.selection()
                                } label: {
                                    Text(value.truncatingRemainder(dividingBy: 1) == 0 ? String(format: "%.0f", value) : String(format: "%.1f", value))
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(isSelected ? Color.black : AppTheme.textPrimary)
                                        .frame(width: 46, height: 38)
                                        .background(
                                            isSelected ? AppTheme.warning : AppTheme.surfaceElevated,
                                            in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                .stroke(isSelected ? AppTheme.warning : AppTheme.border, lineWidth: 1)
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("RIR (répétitions en réserve)")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.textPrimary)
                        Spacer()
                        if rir != nil {
                            Button("Effacer") {
                                rir = nil
                                onSave()
                            }
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.danger)
                        }
                    }

                    HStack(spacing: 8) {
                        ForEach(rirOptions, id: \.self) { value in
                            let isSelected = rir == value
                            Button {
                                rir = isSelected ? nil : value
                                if rir != nil { rpe = nil }
                                onSave()
                                HapticManager.selection()
                            } label: {
                                Text("\(value)")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(isSelected ? Color.black : AppTheme.textPrimary)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 38)
                                    .background(
                                        isSelected ? AppTheme.accentSecondary : AppTheme.surfaceElevated,
                                        in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .stroke(isSelected ? AppTheme.accentSecondary : AppTheme.border, lineWidth: 1)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Spacer(minLength: 0)
            }
            .padding(18)
            .background(AppTheme.background)
            .navigationTitle("Intensité de la série")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("OK") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(AppTheme.accent)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
