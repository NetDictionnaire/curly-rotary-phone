import SwiftUI
import SwiftData

enum AddEditMealMode {
    case addMeal(defaultSlot: MealSlot, date: Date)
    case editMeal(MealEntry)
    case createFavorite(defaultSlot: MealSlot)
    case editFavorite(FavoriteMeal)
}

struct AddEditMealSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let mode: AddEditMealMode
    var onSaved: ((String) -> Void)? = nil

    @State private var name: String = ""
    @State private var itemsSummary: String = ""
    @State private var mealSlot: MealSlot = .lunch
    @State private var servingGramsText: String = "100"
    @State private var caloriesText: String = ""
    @State private var proteinText: String = ""
    @State private var carbsText: String = ""
    @State private var fatText: String = ""
    @State private var sodiumText: String = "0"
    @State private var potassiumText: String = "0"
    @State private var saveAsFavoriteToo: Bool = false
    @State private var showDeleteAlert: Bool = false
    @State private var validationMessage: String? = nil

    private let gramPresets: [Double] = [50, 100, 150, 200, 250]

    init(
        defaultSlot: MealSlot = .lunch,
        date: Date = .now,
        onSaved: ((String) -> Void)? = nil
    ) {
        self.mode = .addMeal(defaultSlot: defaultSlot, date: date)
        self.onSaved = onSaved
    }

    init(meal: MealEntry, onSaved: ((String) -> Void)? = nil) {
        self.mode = .editMeal(meal)
        self.onSaved = onSaved
    }

    init(creatingFavoriteWithDefaultSlot defaultSlot: MealSlot = .lunch, onSaved: ((String) -> Void)? = nil) {
        self.mode = .createFavorite(defaultSlot: defaultSlot)
        self.onSaved = onSaved
    }

    init(favorite: FavoriteMeal, onSaved: ((String) -> Void)? = nil) {
        self.mode = .editFavorite(favorite)
        self.onSaved = onSaved
    }

    private var navigationTitleText: String {
        switch mode {
        case .addMeal: return "Ajouter un repas"
        case .editMeal: return "Modifier le repas"
        case .createFavorite: return "Nouveau favori"
        case .editFavorite: return "Modifier le favori"
        }
    }

    private var isAddMealMode: Bool {
        if case .addMeal = mode { return true }
        return false
    }

    private var isEditMode: Bool {
        switch mode {
        case .editMeal, .editFavorite: return true
        case .addMeal, .createFavorite: return false
        }
    }

    private var parsedCalories: Double { parseNumber(caloriesText) }
    private var parsedProtein: Double { parseNumber(proteinText) }
    private var parsedCarbs: Double { parseNumber(carbsText) }
    private var parsedFat: Double { parseNumber(fatText) }
    private var parsedSodium: Double { parseNumber(sodiumText) }
    private var parsedPotassium: Double { parseNumber(potassiumText) }
    private var parsedGrams: Double { max(0, parseNumber(servingGramsText)) }

    private var macroDerivedCalories: Double {
        (parsedProtein * 4.0) + (parsedCarbs * 4.0) + (parsedFat * 9.0)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        identityCard
                        slotCard
                        servingCard
                        macrosCard
                        microsCard

                        if isAddMealMode {
                            favoriteToggleCard
                        }

                        if let validationMessage {
                            HStack(spacing: 8) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundStyle(AppTheme.danger)
                                Text(validationMessage)
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(AppTheme.danger)
                                Spacer()
                            }
                            .padding(12)
                            .background(AppTheme.danger.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(AppTheme.danger.opacity(0.35), lineWidth: 1)
                            )
                        }

                        saveButton

                        if isEditMode {
                            deleteButton
                        }
                    }
                    .padding(16)
                    .padding(.bottom, 24)
                }
            }
            .navigationTitle(navigationTitleText)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbarBackground(AppTheme.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Annuler") {
                        HapticManager.tap()
                        dismiss()
                    }
                    .foregroundStyle(AppTheme.textSecondary)
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button("Enregistrer") {
                        save()
                    }
                    .fontWeight(.bold)
                    .foregroundStyle(AppTheme.accent)
                }
            }
            .onAppear(perform: populateInitialValues)
            .alert("Supprimer ?", isPresented: $showDeleteAlert) {
                Button("Annuler", role: .cancel) {}
                Button("Supprimer", role: .destructive) {
                    deleteCurrentItem()
                }
            } message: {
                Text("Cette action est définitive.")
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Cards

    private var identityCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("INFORMATIONS", icon: "fork.knife")

            VStack(alignment: .leading, spacing: 6) {
                Text("Nom")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.textSecondary)
                TextField("Ex: Bowl poulet riz", text: $name)
                    .textInputAutocapitalization(.sentences)
                    .padding(12)
                    .background(AppTheme.surfaceElevated)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(AppTheme.border, lineWidth: 1)
                    )
                    .foregroundStyle(AppTheme.textPrimary)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Détails / aliments (optionnel)")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.textSecondary)
                TextField("Ex: 200g poulet, 150g riz basmati, brocoli", text: $itemsSummary, axis: .vertical)
                    .lineLimit(2...4)
                    .padding(12)
                    .background(AppTheme.surfaceElevated)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(AppTheme.border, lineWidth: 1)
                    )
                    .foregroundStyle(AppTheme.textPrimary)
            }
        }
        .ironCard()
    }

    private var slotCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader("MOMENT DU REPAS", icon: "clock")

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(MealSlot.allCases) { slot in
                        let selected = mealSlot == slot
                        Button {
                            HapticManager.selection()
                            withAnimation(.snappy) { mealSlot = slot }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: slot.icon)
                                    .font(.caption.weight(.semibold))
                                Text(slot.rawValue)
                                    .font(.caption.weight(.semibold))
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .foregroundStyle(selected ? AppTheme.background : AppTheme.textPrimary)
                            .background(
                                Capsule().fill(selected ? AppTheme.accent : AppTheme.surfaceElevated)
                            )
                            .overlay(
                                Capsule().strokeBorder(selected ? AppTheme.accent : AppTheme.border, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .ironCard()
    }

    private var servingCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                sectionHeader("PORTION", icon: "scalemass.fill")
                Spacer()
                Text("g / mL")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
            }

            HStack(spacing: 10) {
                TextField("100", text: $servingGramsText)
                    .keyboardType(.decimalPad)
                    .font(.headline.weight(.bold).monospacedDigit())
                    .padding(12)
                    .background(AppTheme.surfaceElevated)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(AppTheme.border, lineWidth: 1)
                    )
                    .foregroundStyle(AppTheme.textPrimary)

                Text("g")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(gramPresets, id: \.self) { preset in
                        let isSelected = abs(parsedGrams - preset) < 0.5
                        Button {
                            HapticManager.selection()
                            servingGramsText = formatCleanNumber(preset)
                        } label: {
                            Text("\(Int(preset)) g")
                                .font(.caption.weight(.semibold).monospacedDigit())
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .foregroundStyle(isSelected ? AppTheme.background : AppTheme.textPrimary)
                                .background(Capsule().fill(isSelected ? AppTheme.accentSecondary : AppTheme.surfaceElevated))
                                .overlay(Capsule().strokeBorder(isSelected ? AppTheme.accentSecondary : AppTheme.border, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .ironCard()
    }

    private var macrosCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                sectionHeader("CALORIES & MACROS", icon: "flame.fill")
                Spacer()
                if macroDerivedCalories > 0 {
                    Button {
                        HapticManager.light()
                        caloriesText = formatCleanNumber(round(macroDerivedCalories))
                    } label: {
                        Text("Est. \(Int(round(macroDerivedCalories))) kcal")
                            .font(.caption2.weight(.semibold).monospacedDigit())
                            .foregroundStyle(AppTheme.accent)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(AppTheme.accent.opacity(0.14)))
                    }
                    .buttonStyle(.plain)
                }
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                macroInputField(title: "Calories", unit: "kcal", text: $caloriesText, color: AppTheme.accent)
                macroInputField(title: "Protéines", unit: "g", text: $proteinText, color: AppTheme.accentSecondary)
                macroInputField(title: "Glucides", unit: "g", text: $carbsText, color: AppTheme.accent)
                macroInputField(title: "Lipides", unit: "g", text: $fatText, color: AppTheme.warning)
            }
        }
        .ironCard()
    }

    private var microsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("ÉLECTROLYTES (OPTIONNEL)", icon: "bolt.heart.fill")

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                macroInputField(title: "Sodium", unit: "mg", text: $sodiumText, color: Color(hex: "#64D2FF"))
                macroInputField(title: "Potassium", unit: "mg", text: $potassiumText, color: Color(hex: "#BF5AF2"))
            }
        }
        .ironCard()
    }

    private var favoriteToggleCard: some View {
        Toggle(isOn: $saveAsFavoriteToo) {
            HStack(spacing: 10) {
                Image(systemName: saveAsFavoriteToo ? "star.fill" : "star")
                    .foregroundStyle(saveAsFavoriteToo ? AppTheme.warning : AppTheme.textSecondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Sauvegarder en favori")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("Permet un ajout en 1 tap depuis Nutrition")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
        }
        .tint(AppTheme.accent)
        .ironCard()
    }

    private var saveButton: some View {
        Button {
            save()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                Text(isEditMode ? "Mettre à jour" : (saveAsFavoriteToo ? "Enregistrer + Favori" : "Enregistrer"))
                    .fontWeight(.bold)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .foregroundStyle(AppTheme.background)
            .background(AppTheme.accent)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var deleteButton: some View {
        Button(role: .destructive) {
            HapticManager.warning()
            showDeleteAlert = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "trash.fill")
                Text("Supprimer")
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .foregroundStyle(AppTheme.danger)
            .background(AppTheme.danger.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(AppTheme.danger.opacity(0.3), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Helpers

    private func sectionHeader(_ title: String, icon: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.caption2.weight(.bold))
                .foregroundStyle(AppTheme.accent)
            Text(title)
                .font(.caption.weight(.bold))
                .tracking(0.8)
                .foregroundStyle(AppTheme.textSecondary)
        }
    }

    private func macroInputField(title: String, unit: String, text: Binding<String>, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Circle()
                    .fill(color)
                    .frame(width: 7, height: 7)
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.textSecondary)
            }

            HStack(spacing: 4) {
                TextField("0", text: text)
                    .keyboardType(.decimalPad)
                    .font(.headline.weight(.bold).monospacedDigit())
                    .foregroundStyle(AppTheme.textPrimary)
                Text(unit)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
            }
            .padding(10)
            .background(AppTheme.surfaceElevated)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(AppTheme.border, lineWidth: 1)
            )
        }
    }

    private func populateInitialValues() {
        switch mode {
        case .addMeal(let defaultSlot, _):
            mealSlot = defaultSlot
        case .createFavorite(let defaultSlot):
            mealSlot = defaultSlot
        case .editMeal(let meal):
            name = meal.name
            itemsSummary = meal.itemsSummary
            mealSlot = meal.mealSlot
            servingGramsText = formatCleanNumber(meal.servingGrams)
            caloriesText = formatCleanNumber(meal.calories)
            proteinText = formatCleanNumber(meal.proteinG)
            carbsText = formatCleanNumber(meal.carbsG)
            fatText = formatCleanNumber(meal.fatG)
            sodiumText = formatCleanNumber(meal.sodiumMg)
            potassiumText = formatCleanNumber(meal.potassiumMg)
        case .editFavorite(let fav):
            name = fav.name
            itemsSummary = fav.itemsSummary
            mealSlot = fav.mealSlot
            servingGramsText = formatCleanNumber(fav.defaultGrams)
            caloriesText = formatCleanNumber(fav.calories)
            proteinText = formatCleanNumber(fav.proteinG)
            carbsText = formatCleanNumber(fav.carbsG)
            fatText = formatCleanNumber(fav.fatG)
            sodiumText = formatCleanNumber(fav.sodiumMg)
            potassiumText = formatCleanNumber(fav.potassiumMg)
        }
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            validationMessage = "Indique un nom pour ce repas."
            HapticManager.error()
            return
        }

        let finalCalories = parsedCalories > 0 ? parsedCalories : macroDerivedCalories
        guard finalCalories > 0 || parsedProtein > 0 || parsedCarbs > 0 || parsedFat > 0 else {
            validationMessage = "Saisis les calories ou au moins un macro."
            HapticManager.error()
            return
        }

        validationMessage = nil
        let trimmedSummary = itemsSummary.trimmingCharacters(in: .whitespacesAndNewlines)
        let grams = parsedGrams > 0 ? parsedGrams : 100

        switch mode {
        case .addMeal(_, let date):
            let entry = MealEntry(
                name: trimmedName,
                itemsSummary: trimmedSummary,
                calories: max(0, finalCalories),
                proteinG: max(0, parsedProtein),
                carbsG: max(0, parsedCarbs),
                fatG: max(0, parsedFat),
                sodiumMg: max(0, parsedSodium),
                potassiumMg: max(0, parsedPotassium),
                servingGrams: grams,
                source: .manual,
                mealSlot: mealSlot,
                photoData: nil,
                date: date
            )
            modelContext.insert(entry)

            if saveAsFavoriteToo {
                let favorite = FavoriteMeal(
                    name: trimmedName,
                    itemsSummary: trimmedSummary,
                    calories: max(0, finalCalories),
                    proteinG: max(0, parsedProtein),
                    carbsG: max(0, parsedCarbs),
                    fatG: max(0, parsedFat),
                    sodiumMg: max(0, parsedSodium),
                    potassiumMg: max(0, parsedPotassium),
                    defaultGrams: grams,
                    mealSlot: mealSlot
                )
                modelContext.insert(favorite)
            }
            try? modelContext.save()
            IronTrackBackupManager.scheduleAutoBackup(context: modelContext)
            HapticManager.success()
            onSaved?(saveAsFavoriteToo ? "Repas ajouté & sauvé en favori" : "Repas ajouté : \(trimmedName)")

        case .editMeal(let meal):
            meal.name = trimmedName
            meal.itemsSummary = trimmedSummary
            meal.mealSlot = mealSlot
            meal.servingGrams = grams
            meal.calories = max(0, finalCalories)
            meal.proteinG = max(0, parsedProtein)
            meal.carbsG = max(0, parsedCarbs)
            meal.fatG = max(0, parsedFat)
            meal.sodiumMg = max(0, parsedSodium)
            meal.potassiumMg = max(0, parsedPotassium)
            try? modelContext.save()
            IronTrackBackupManager.scheduleAutoBackup(context: modelContext)
            HapticManager.success()
            onSaved?("Repas mis à jour")

        case .createFavorite:
            let favorite = FavoriteMeal(
                name: trimmedName,
                itemsSummary: trimmedSummary,
                calories: max(0, finalCalories),
                proteinG: max(0, parsedProtein),
                carbsG: max(0, parsedCarbs),
                fatG: max(0, parsedFat),
                sodiumMg: max(0, parsedSodium),
                potassiumMg: max(0, parsedPotassium),
                defaultGrams: grams,
                mealSlot: mealSlot
            )
            modelContext.insert(favorite)
            try? modelContext.save()
            IronTrackBackupManager.scheduleAutoBackup(context: modelContext)
            HapticManager.success()
            onSaved?("Favori créé : \(trimmedName)")

        case .editFavorite(let fav):
            fav.name = trimmedName
            fav.itemsSummary = trimmedSummary
            fav.mealSlot = mealSlot
            fav.defaultGrams = grams
            fav.calories = max(0, finalCalories)
            fav.proteinG = max(0, parsedProtein)
            fav.carbsG = max(0, parsedCarbs)
            fav.fatG = max(0, parsedFat)
            fav.sodiumMg = max(0, parsedSodium)
            fav.potassiumMg = max(0, parsedPotassium)
            try? modelContext.save()
            IronTrackBackupManager.scheduleAutoBackup(context: modelContext)
            HapticManager.success()
            onSaved?("Favori mis à jour")
        }

        dismiss()
    }

    private func deleteCurrentItem() {
        switch mode {
        case .editMeal(let meal):
            modelContext.delete(meal)
            try? modelContext.save()
            IronTrackBackupManager.scheduleAutoBackup(context: modelContext)
            HapticManager.warning()
            onSaved?("Repas supprimé")
            dismiss()
        case .editFavorite(let fav):
            modelContext.delete(fav)
            try? modelContext.save()
            IronTrackBackupManager.scheduleAutoBackup(context: modelContext)
            HapticManager.warning()
            onSaved?("Favori supprimé")
            dismiss()
        case .addMeal, .createFavorite:
            break
        }
    }
}

// MARK: - Shared Nutrition Formatting Helpers

func parseNumber(_ raw: String) -> Double {
    let cleaned = raw
        .trimmingCharacters(in: .whitespacesAndNewlines)
        .replacingOccurrences(of: ",", with: ".")
    return Double(cleaned) ?? 0
}

func formatCleanNumber(_ value: Double) -> String {
    if value == 0 { return "0" }
    if abs(value.rounded() - value) < 0.05 {
        return String(format: "%.0f", value)
    }
    return String(format: "%.1f", value)
}
