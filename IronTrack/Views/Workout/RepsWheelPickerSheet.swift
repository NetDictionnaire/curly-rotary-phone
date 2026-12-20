import SwiftUI
import UIKit

struct RepsWheelPickerSheet: View {
    @Binding var reps: Int
    let suggestedReps: Int?
    let onSave: () -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var selection: Int = 10
    @State private var hasAppeared: Bool = false

    private let quickValues = [6, 8, 10, 12, 15, 20]
    private let repRange = 1...60

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                // Quick preset row
                HStack(spacing: 8) {
                    ForEach(quickValues, id: \.self) { value in
                        let isSelected = selection == value
                        Button {
                            updateSelection(to: value)
                        } label: {
                            Text("\(value)")
                                .font(.subheadline.weight(.bold).monospaced())
                                .foregroundStyle(isSelected ? Color.black : AppTheme.textPrimary)
                                .frame(maxWidth: .infinity)
                                .frame(height: 34)
                                .background(
                                    isSelected ? AppTheme.accent : AppTheme.surfaceElevated,
                                    in: Capsule()
                                )
                                .overlay(
                                    Capsule()
                                        .strokeBorder(isSelected ? AppTheme.accent : AppTheme.border, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)

                // Haptic wheel picker flanked by thumb -1 / +1 buttons
                HStack(spacing: 12) {
                    Button {
                        updateSelection(to: max(repRange.lowerBound, selection - 1))
                    } label: {
                        Image(systemName: "minus")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(AppTheme.textPrimary)
                            .frame(width: 52, height: 52)
                            .background(AppTheme.surfaceElevated, in: Circle())
                            .overlay(
                                Circle()
                                    .strokeBorder(AppTheme.border, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(selection <= repRange.lowerBound)
                    .accessibilityLabel("Retirer une répétition")

                    Picker("Répétitions", selection: $selection) {
                        ForEach(repRange, id: \.self) { value in
                            Text("\(value) rep\(value > 1 ? "s" : "")")
                                .font(.system(size: 22, weight: .bold, design: .rounded))
                                .foregroundStyle(AppTheme.textPrimary)
                                .tag(value)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(height: 138)
                    .clipped()
                    .onChange(of: selection) { _, _ in
                        guard hasAppeared else { return }
                        UISelectionFeedbackGenerator().selectionChanged()
                    }

                    Button {
                        updateSelection(to: min(repRange.upperBound, selection + 1))
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(AppTheme.textPrimary)
                            .frame(width: 52, height: 52)
                            .background(AppTheme.surfaceElevated, in: Circle())
                            .overlay(
                                Circle()
                                    .strokeBorder(AppTheme.border, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(selection >= repRange.upperBound)
                    .accessibilityLabel("Ajouter une répétition")
                }
                .padding(.horizontal, 16)

                // Optional previous suggestion chip + confirm button
                VStack(spacing: 10) {
                    if let suggestedReps, suggestedReps >= repRange.lowerBound, suggestedReps <= repRange.upperBound, suggestedReps != selection {
                        Button {
                            updateSelection(to: suggestedReps)
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "arrow.counterclockwise")
                                    .font(.caption2.weight(.bold))
                                Text("Précédent : \(suggestedReps) reps")
                                    .font(.caption.weight(.semibold))
                            }
                            .foregroundStyle(AppTheme.accentSecondary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(AppTheme.accentSecondary.opacity(0.14), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        reps = selection
                        onSave()
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        dismiss()
                    } label: {
                        Text("Valider · \(selection) rep\(selection > 1 ? "s" : "")")
                            .font(.headline.weight(.bold))
                            .foregroundStyle(Color.black)
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(AppTheme.accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)

                Spacer(minLength: 0)
            }
            .padding(.top, 10)
            .background(AppTheme.background)
            .navigationTitle("Répétitions")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fermer") {
                        dismiss()
                    }
                    .foregroundStyle(AppTheme.textSecondary)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            if reps >= repRange.lowerBound && reps <= repRange.upperBound {
                selection = reps
            } else if let suggestedReps, suggestedReps >= repRange.lowerBound && suggestedReps <= repRange.upperBound {
                selection = suggestedReps
            } else {
                selection = 10
            }
            Task { @MainActor in
                hasAppeared = true
            }
        }
    }

    private func updateSelection(to newValue: Int) {
        let clamped = min(repRange.upperBound, max(repRange.lowerBound, newValue))
        guard clamped != selection else { return }
        withAnimation(.snappy(duration: 0.18)) {
            selection = clamped
        }
    }
}
