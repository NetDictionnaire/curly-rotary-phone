import SwiftUI
import SwiftData

struct FoodSearchSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    var defaultSlot: MealSlot = .lunch
    var targetDate: Date = .now
    var onLogged: ((String) -> Void)? = nil

    enum SourceFilter: String, CaseIterable, Identifiable {
        case all = "Tous"
        case usda = "USDA"
        case openFoodFacts = "OFF"

        var id: String { rawValue }
    }

    @State private var searchText: String = ""
    @State private var sourceFilter: SourceFilter = .all
    @State private var remoteResults: [FoodProduct] = []
    @State private var isSearchingRemote: Bool = false
    @State private var remoteErrorMessage: String? = nil
    @State private var hasSearchedRemote: Bool = false
    @State private var selectedProduct: FoodProduct? = nil
    @State private var searchTask: Task<Void, Never>? = nil

    private var localMatches: [FoodProduct] {
        let trimmed = normalizeFoodQuery(searchText)
        if trimmed.isEmpty {
            return CommonFoodsCatalog.all
        }
        return CommonFoodsCatalog.all.filter { product in
            let haystack = normalizeFoodQuery("\(product.name) \(product.brand)")
            return trimmed.split(separator: " ").allSatisfy { token in
                haystack.contains(token)
            }
        }
    }

    private var displayedProducts: [FoodProduct] {
        switch sourceFilter {
        case .all:
            return localMatches + remoteResults
        case .usda:
            return localMatches
        case .openFoodFacts:
            return remoteResults
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()

                VStack(spacing: 12) {
                    searchBar
                    filterStrip
                    resultsList
                }
                .padding(.top, 8)
            }
            .navigationTitle("Rechercher un aliment")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbarBackground(AppTheme.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Fermer") {
                        HapticManager.tap()
                        dismiss()
                    }
                    .foregroundStyle(AppTheme.textSecondary)
                }
            }
            .sheet(item: $selectedProduct) { product in
                FoodPortionAdjusterSheet(
                    product: product,
                    source: .search,
                    defaultSlot: defaultSlot,
                    targetDate: targetDate,
                    onLogged: { message in
                        onLogged?(message)
                        dismiss()
                    }
                )
            }
            .onChange(of: searchText) { _, newValue in
                scheduleRemoteSearch(for: newValue)
            }
            .onDisappear {
                searchTask?.cancel()
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Search UI

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(AppTheme.textSecondary)

            TextField("Poulet, avoine, skyr, produit...", text: $searchText)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .foregroundStyle(AppTheme.textPrimary)
                .onSubmit {
                    triggerRemoteSearchNow()
                }

            if isSearchingRemote {
                ProgressView()
                    .tint(AppTheme.accent)
                    .scaleEffect(0.8)
            } else if !searchText.isEmpty {
                Button {
                    HapticManager.tap()
                    searchText = ""
                    remoteResults = []
                    remoteErrorMessage = nil
                    hasSearchedRemote = false
                    searchTask?.cancel()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(AppTheme.textSecondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(AppTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(AppTheme.border, lineWidth: 1)
        )
        .padding(.horizontal, 16)
    }

    private var filterStrip: some View {
        HStack(spacing: 8) {
            ForEach(SourceFilter.allCases) { filter in
                let isSelected = sourceFilter == filter
                Button {
                    HapticManager.selection()
                    withAnimation(.snappy) { sourceFilter = filter }
                } label: {
                    HStack(spacing: 5) {
                        Text(filter.rawValue)
                        if filter == .usda {
                            Text("\(localMatches.count)")
                                .font(.caption2.monospacedDigit())
                                .opacity(0.8)
                        } else if filter == .openFoodFacts && !remoteResults.isEmpty {
                            Text("\(remoteResults.count)")
                                .font(.caption2.monospacedDigit())
                                .opacity(0.8)
                        }
                    }
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .foregroundStyle(isSelected ? AppTheme.background : AppTheme.textPrimary)
                    .background(Capsule().fill(isSelected ? AppTheme.accent : AppTheme.surface))
                    .overlay(Capsule().strokeBorder(isSelected ? AppTheme.accent : AppTheme.border, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }

            Spacer()

            if searchText.trimmingCharacters(in: .whitespacesAndNewlines).count >= 2 {
                Button {
                    HapticManager.light()
                    triggerRemoteSearchNow()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.clockwise")
                        Text("OFF")
                    }
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.accentSecondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(AppTheme.accentSecondary.opacity(0.14)))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
    }

    private var resultsList: some View {
        ScrollView {
            LazyVStack(spacing: 10) {
                if let remoteErrorMessage, sourceFilter != .usda {
                    HStack(spacing: 8) {
                        Image(systemName: "wifi.exclamationmark")
                            .foregroundStyle(AppTheme.warning)
                        Text(remoteErrorMessage)
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                        Spacer()
                    }
                    .padding(12)
                    .background(AppTheme.warning.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(AppTheme.warning.opacity(0.3), lineWidth: 1)
                    )
                }

                if displayedProducts.isEmpty {
                    emptyStateView
                } else {
                    if sourceFilter == .all && !localMatches.isEmpty && searchText.isEmpty {
                        HStack {
                            Text("ALIMENTS BRUTS USDA (POUR 100 G)")
                                .font(.caption2.weight(.bold))
                                .tracking(0.8)
                                .foregroundStyle(AppTheme.textSecondary)
                            Spacer()
                        }
                        .padding(.top, 4)
                    }

                    ForEach(displayedProducts) { product in
                        foodRow(product)
                    }

                    if sourceFilter == .all && searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        HStack(spacing: 8) {
                            Image(systemName: "globe.europe.africa.fill")
                                .foregroundStyle(AppTheme.accentSecondary)
                            Text("Tape au moins 2 lettres pour chercher aussi sur Open Food Facts.")
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                            Spacer()
                        }
                        .padding(12)
                        .background(AppTheme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(AppTheme.border, lineWidth: 1)
                        )
                        .padding(.top, 4)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
    }

    private func foodRow(_ product: FoodProduct) -> some View {
        Button {
            HapticManager.light()
            selectedProduct = product
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        Text(product.name)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.textPrimary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)

                        Text(product.isLocalUSDA ? "USDA" : "OFF")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(product.isLocalUSDA ? AppTheme.accent : AppTheme.accentSecondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(
                                Capsule().fill((product.isLocalUSDA ? AppTheme.accent : AppTheme.accentSecondary).opacity(0.14))
                            )
                    }

                    if !product.brand.isEmpty && product.brand.caseInsensitiveCompare(product.sourceLabel) != .orderedSame {
                        Text(product.brand)
                            .font(.caption2)
                            .foregroundStyle(AppTheme.textSecondary)
                            .lineLimit(1)
                    }

                    HStack(spacing: 8) {
                        macroMiniChip("P", value: product.proteinPer100g, color: AppTheme.accentSecondary)
                        macroMiniChip("G", value: product.carbsPer100g, color: AppTheme.accent)
                        macroMiniChip("L", value: product.fatPer100g, color: AppTheme.warning)
                    }
                }

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 3) {
                    Text("\(Int(round(product.caloriesPer100g)))")
                        .font(.headline.weight(.bold).monospacedDigit())
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("kcal / 100g")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Image(systemName: "plus.circle.fill")
                    .font(.title3)
                    .foregroundStyle(AppTheme.accent)
            }
            .ironCard(padding: 12)
        }
        .buttonStyle(.plain)
    }

    private func macroMiniChip(_ label: String, value: Double, color: Color) -> some View {
        HStack(spacing: 2) {
            Text(label)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(color)
            Text("\(formatCleanNumber(value))g")
                .font(.system(size: 11, weight: .medium).monospacedDigit())
                .foregroundStyle(AppTheme.textSecondary)
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 12) {
            Image(systemName: isSearchingRemote ? "magnifyingglass" : "tray")
                .font(.system(size: 34))
                .foregroundStyle(AppTheme.textSecondary)

            Text(isSearchingRemote
                 ? "Recherche sur Open Food Facts..."
                 : (hasSearchedRemote ? "Aucun aliment trouvé" : "Commence à taper pour rechercher"))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppTheme.textPrimary)

            if sourceFilter == .openFoodFacts && searchText.trimmingCharacters(in: .whitespacesAndNewlines).count < 2 {
                Text("Saisis au moins 2 caractères pour interroger Open Food Facts.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
    }

    // MARK: - Remote Search Logic

    private func scheduleRemoteSearch(for rawQuery: String) {
        searchTask?.cancel()
        remoteErrorMessage = nil

        let trimmed = rawQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else {
            remoteResults = []
            isSearchingRemote = false
            hasSearchedRemote = false
            return
        }

        searchTask = Task {
            try? await Task.sleep(for: .milliseconds(450))
            guard !Task.isCancelled else { return }
            await runRemoteSearch(query: trimmed)
        }
    }

    private func triggerRemoteSearchNow() {
        searchTask?.cancel()
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else { return }
        searchTask = Task {
            await runRemoteSearch(query: trimmed)
        }
    }

    @MainActor
    private func runRemoteSearch(query: String) async {
        isSearchingRemote = true
        remoteErrorMessage = nil
        do {
            let results = try await OpenFoodFactsService.searchProducts(query: query)
            guard !Task.isCancelled else { return }
            remoteResults = results
            hasSearchedRemote = true
        } catch {
            guard !Task.isCancelled else { return }
            remoteErrorMessage = "Open Food Facts indisponible : les résultats USDA locaux restent accessibles."
            hasSearchedRemote = true
        }
        isSearchingRemote = false
    }

    private func normalizeFoodQuery(_ text: String) -> String {
        text
            .lowercased()
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "fr_FR"))
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

// MARK: - Shared Portion Adjuster Sheet (used by Search & Barcode)

struct FoodPortionAdjusterSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let product: FoodProduct
    let source: MealSource
    var defaultSlot: MealSlot = .lunch
    var targetDate: Date = .now
    var onLogged: ((String) -> Void)? = nil

    @State private var gramsText: String = "100"
    @State private var mealSlot: MealSlot = .lunch
    @State private var savedFavoriteFeedback: Bool = false

    private let presets: [Double] = [50, 100, 150, 200, 250]

    private var grams: Double {
        max(0, parseNumber(gramsText))
    }

    private var factor: Double {
        grams / 100.0
    }

    private var scaledCalories: Double { product.caloriesPer100g * factor }
    private var scaledProtein: Double { product.proteinPer100g * factor }
    private var scaledCarbs: Double { product.carbsPer100g * factor }
    private var scaledFat: Double { product.fatPer100g * factor }
    private var scaledSodium: Double { product.sodiumMgPer100g * factor }
    private var scaledPotassium: Double { product.potassiumMgPer100g * factor }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        headerCard
                        gramsAdjusterCard
                        liveNutritionCard
                        slotPickerCard
                        actionButtons
                    }
                    .padding(16)
                    .padding(.bottom, 24)
                }
            }
            .navigationTitle("Ajuster la portion")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbarBackground(AppTheme.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Fermer") {
                        HapticManager.tap()
                        dismiss()
                    }
                    .foregroundStyle(AppTheme.textSecondary)
                }
            }
            .onAppear {
                mealSlot = defaultSlot
            }
        }
        .preferredColorScheme(.dark)
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(product.sourceLabel)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(product.isLocalUSDA ? AppTheme.accent : AppTheme.accentSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(
                        Capsule().fill((product.isLocalUSDA ? AppTheme.accent : AppTheme.accentSecondary).opacity(0.14))
                    )
                Spacer()
                Text("Valeurs / 100g : \(Int(round(product.caloriesPer100g))) kcal")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(AppTheme.textSecondary)
            }

            Text(product.name)
                .font(.title3.weight(.bold))
                .foregroundStyle(AppTheme.textPrimary)

            if !product.brand.isEmpty && product.brand.caseInsensitiveCompare(product.sourceLabel) != .orderedSame {
                Text(product.brand)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .ironCard()
    }

    private var gramsAdjusterCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("QUANTITÉ (G / ML)")
                .font(.caption.weight(.bold))
                .tracking(0.8)
                .foregroundStyle(AppTheme.textSecondary)

            HStack(spacing: 10) {
                Button {
                    HapticManager.light()
                    let next = max(10, grams - 25)
                    gramsText = formatCleanNumber(next)
                } label: {
                    Image(systemName: "minus")
                        .font(.headline.weight(.bold))
                        .foregroundStyle(AppTheme.textPrimary)
                        .frame(width: 44, height: 44)
                        .background(AppTheme.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(AppTheme.border, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)

                HStack {
                    TextField("100", text: $gramsText)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.center)
                        .font(.title2.weight(.bold).monospacedDigit())
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("g")
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(AppTheme.textSecondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(AppTheme.surfaceElevated)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(AppTheme.accent.opacity(0.6), lineWidth: 1.5)
                )

                Button {
                    HapticManager.light()
                    gramsText = formatCleanNumber(grams + 25)
                } label: {
                    Image(systemName: "plus")
                        .font(.headline.weight(.bold))
                        .foregroundStyle(AppTheme.textPrimary)
                        .frame(width: 44, height: 44)
                        .background(AppTheme.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(AppTheme.border, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 8) {
                ForEach(presets, id: \.self) { preset in
                    let isSelected = abs(grams - preset) < 0.5
                    Button {
                        HapticManager.selection()
                        gramsText = formatCleanNumber(preset)
                    } label: {
                        Text("\(Int(preset))g")
                            .font(.caption.weight(.semibold).monospacedDigit())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .foregroundStyle(isSelected ? AppTheme.background : AppTheme.textPrimary)
                            .background(Capsule().fill(isSelected ? AppTheme.accent : AppTheme.surfaceElevated))
                            .overlay(Capsule().strokeBorder(isSelected ? AppTheme.accent : AppTheme.border, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .ironCard()
    }

    private var liveNutritionCard: some View {
        VStack(spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("TOTAL POUR \(formatCleanNumber(grams)) G")
                        .font(.caption2.weight(.bold))
                        .tracking(0.8)
                        .foregroundStyle(AppTheme.textSecondary)
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(Int(round(scaledCalories)))")
                            .font(.system(size: 36, weight: .bold).monospacedDigit())
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("kcal")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.accent)
                    }
                }
                Spacer()
            }

            HStack(spacing: 10) {
                macroStatPill("Protéines", value: "\(formatCleanNumber(scaledProtein)) g", color: AppTheme.accentSecondary)
                macroStatPill("Glucides", value: "\(formatCleanNumber(scaledCarbs)) g", color: AppTheme.accent)
                macroStatPill("Lipides", value: "\(formatCleanNumber(scaledFat)) g", color: AppTheme.warning)
            }

            HStack(spacing: 12) {
                HStack(spacing: 5) {
                    Image(systemName: "drop.fill")
                        .font(.caption2)
                        .foregroundStyle(Color(hex: "#64D2FF"))
                    Text("Na : \(Int(round(scaledSodium))) mg")
                        .font(.caption.weight(.medium).monospacedDigit())
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
                HStack(spacing: 5) {
                    Image(systemName: "bolt.fill")
                        .font(.caption2)
                        .foregroundStyle(Color(hex: "#BF5AF2"))
                    Text("K : \(Int(round(scaledPotassium))) mg")
                        .font(.caption.weight(.medium).monospacedDigit())
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
            .padding(.top, 2)
        }
        .ironCard()
    }

    private func macroStatPill(_ label: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.headline.weight(.bold).monospacedDigit())
                .foregroundStyle(color)
            Text(label)
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(AppTheme.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(color.opacity(0.28), lineWidth: 1)
        )
    }

    private var slotPickerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("MOMENT DU REPAS")
                .font(.caption.weight(.bold))
                .tracking(0.8)
                .foregroundStyle(AppTheme.textSecondary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(MealSlot.allCases) { slot in
                        let selected = mealSlot == slot
                        Button {
                            HapticManager.selection()
                            mealSlot = slot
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
                            .background(Capsule().fill(selected ? AppTheme.accent : AppTheme.surfaceElevated))
                            .overlay(Capsule().strokeBorder(selected ? AppTheme.accent : AppTheme.border, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .ironCard()
    }

    private var actionButtons: some View {
        VStack(spacing: 10) {
            Button {
                saveMeal()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "plus.circle.fill")
                    Text("Ajouter")
                        .fontWeight(.bold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .foregroundStyle(AppTheme.background)
                .background(grams > 0 ? AppTheme.accent : AppTheme.textSecondary.opacity(0.4))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)
            .disabled(grams <= 0)

            Button {
                saveFavorite()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: savedFavoriteFeedback ? "checkmark.circle.fill" : "star.fill")
                    Text(savedFavoriteFeedback ? "Sauvegardé en favori" : "Sauver en favori")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .foregroundStyle(savedFavoriteFeedback ? AppTheme.accent : AppTheme.warning)
                .background((savedFavoriteFeedback ? AppTheme.accent : AppTheme.warning).opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder((savedFavoriteFeedback ? AppTheme.accent : AppTheme.warning).opacity(0.35), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
            .disabled(grams <= 0 || savedFavoriteFeedback)
        }
    }

    private func formattedSummary(includeGrams: Bool) -> String {
        let hasDistinctBrand = !product.brand.isEmpty && product.brand.caseInsensitiveCompare(product.sourceLabel) != .orderedSame
        let base = hasDistinctBrand ? "\(product.brand) · \(product.sourceLabel)" : product.sourceLabel
        return includeGrams ? "\(base) · \(formatCleanNumber(grams)) g" : base
    }

    private func saveMeal() {
        let entry = MealEntry(
            name: product.name,
            itemsSummary: formattedSummary(includeGrams: true),
            calories: scaledCalories,
            proteinG: scaledProtein,
            carbsG: scaledCarbs,
            fatG: scaledFat,
            sodiumMg: scaledSodium,
            potassiumMg: scaledPotassium,
            servingGrams: grams,
            source: source,
            mealSlot: mealSlot,
            photoData: nil,
            date: targetDate
        )
        modelContext.insert(entry)
        try? modelContext.save()
        IronTrackBackupManager.scheduleAutoBackup(context: modelContext)
        HapticManager.success()
        onLogged?("Ajouté : \(product.name) (\(Int(round(scaledCalories))) kcal)")
        dismiss()
    }

    private func saveFavorite() {
        let favorite = FavoriteMeal(
            name: product.name,
            itemsSummary: formattedSummary(includeGrams: false),
            calories: scaledCalories,
            proteinG: scaledProtein,
            carbsG: scaledCarbs,
            fatG: scaledFat,
            sodiumMg: scaledSodium,
            potassiumMg: scaledPotassium,
            defaultGrams: grams,
            mealSlot: mealSlot
        )
        modelContext.insert(favorite)
        try? modelContext.save()
        IronTrackBackupManager.scheduleAutoBackup(context: modelContext)
        HapticManager.success()
        withAnimation(.snappy) {
            savedFavoriteFeedback = true
        }
    }
}
