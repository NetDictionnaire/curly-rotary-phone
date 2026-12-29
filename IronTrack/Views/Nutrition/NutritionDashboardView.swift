import SwiftUI
import SwiftData
import Charts
import UIKit

struct NutritionDashboardView: View {
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \MealEntry.date, order: .reverse)
    private var allMeals: [MealEntry]

    @Query(sort: \FavoriteMeal.createdAt, order: .reverse)
    private var favorites: [FavoriteMeal]

    @Query(sort: \BodyweightLog.date, order: .forward)
    private var bodyweightLogs: [BodyweightLog]

    @State private var selectedDate: Date = .now
    @State private var showPhotoSnapSheet: Bool = false
    @State private var showBarcodeSheet: Bool = false
    @State private var showSearchSheet: Bool = false
    @State private var showAddManualSheet: Bool = false
    @State private var showCreateFavoriteSheet: Bool = false
    @State private var showGoalSheet: Bool = false
    @State private var showAddBodyweightSheet: Bool = false

    @State private var editingMeal: MealEntry? = nil
    @State private var editingFavorite: FavoriteMeal? = nil

    @State private var toastMessage: String? = nil
    @State private var toastTask: Task<Void, Never>? = nil

    private var profile: UserProfileStore { UserProfileStore.shared }

    private var dayMeals: [MealEntry] {
        let calendar = Calendar.current
        return allMeals.filter { calendar.isDate($0.date, inSameDayAs: selectedDate) }
    }

    private var totalCalories: Double { dayMeals.reduce(0) { $0 + $1.calories } }
    private var totalProtein: Double { dayMeals.reduce(0) { $0 + $1.proteinG } }
    private var totalCarbs: Double { dayMeals.reduce(0) { $0 + $1.carbsG } }
    private var totalFat: Double { dayMeals.reduce(0) { $0 + $1.fatG } }
    private var totalSodium: Double { dayMeals.reduce(0) { $0 + $1.sodiumMg } }
    private var totalPotassium: Double { dayMeals.reduce(0) { $0 + $1.potassiumMg } }

    private var remainingCalories: Double {
        profile.targetCalories - totalCalories
    }

    private var calorieProgress: Double {
        guard profile.targetCalories > 0 else { return 0 }
        return min(max(totalCalories / profile.targetCalories, 0), 1.0)
    }

    private var canGoNextDay: Bool {
        !Calendar.current.isDateInToday(selectedDate) && selectedDate < .now
    }

    private var suggestedSlot: MealSlot {
        let hour = Calendar.current.component(.hour, from: .now)
        switch hour {
        case 5..<11: return .breakfast
        case 11..<15: return .lunch
        case 15..<18: return .snack
        default: return .dinner
        }
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                IronAmbientBackground(primaryGlow: AppTheme.accent, secondaryGlow: AppTheme.warning)

                ScrollView {
                    VStack(spacing: 16) {
                        dateSwitcherBar
                        heroCalorieMacroCard
                        quickActionBar
                        favoritesStripCard
                        dailyMealsSection
                        bodyweightSparklineCard
                    }
                    .padding(16)
                    .padding(.bottom, 28)
                }

                if let toastMessage {
                    toastOverlay(toastMessage)
                        .padding(.bottom, 14)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .zIndex(20)
                }
            }
            .navigationTitle("Nutrition")
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbarBackground(AppTheme.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        HapticManager.tap()
                        showGoalSheet = true
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "target")
                                .font(.subheadline.weight(.semibold))
                            Text(profile.nutritionGoal.rawValue)
                                .font(.caption.weight(.bold))
                        }
                        .foregroundStyle(AppTheme.accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(AppTheme.accent.opacity(0.14)))
                        .overlay(Capsule().strokeBorder(AppTheme.accent.opacity(0.3), lineWidth: 1))
                    }
                }
            }
            .sheet(isPresented: $showPhotoSnapSheet) {
                MealPhotoSnapSheet(defaultSlot: suggestedSlot, targetDate: dateForNewEntry) { msg in
                    showToast(msg)
                }
            }
            .sheet(isPresented: $showBarcodeSheet) {
                BarcodeScannerView(defaultSlot: suggestedSlot, targetDate: dateForNewEntry) { msg in
                    showToast(msg)
                }
            }
            .sheet(isPresented: $showSearchSheet) {
                FoodSearchSheet(defaultSlot: suggestedSlot, targetDate: dateForNewEntry) { msg in
                    showToast(msg)
                }
            }
            .sheet(isPresented: $showAddManualSheet) {
                AddEditMealSheet(defaultSlot: suggestedSlot, date: dateForNewEntry) { msg in
                    showToast(msg)
                }
            }
            .sheet(isPresented: $showCreateFavoriteSheet) {
                AddEditMealSheet(creatingFavoriteWithDefaultSlot: suggestedSlot) { msg in
                    showToast(msg)
                }
            }
            .sheet(item: $editingMeal) { meal in
                AddEditMealSheet(meal: meal) { msg in
                    showToast(msg)
                }
            }
            .sheet(item: $editingFavorite) { fav in
                AddEditMealSheet(favorite: fav) { msg in
                    showToast(msg)
                }
            }
            .sheet(isPresented: $showGoalSheet) {
                NutritionGoalSheet()
            }
            .sheet(isPresented: $showAddBodyweightSheet) {
                AddBodyweightSheet(onSaved: { msg in
                    showToast(msg)
                })
            }
        }
        .preferredColorScheme(.dark)
    }

    private var dateForNewEntry: Date {
        if Calendar.current.isDateInToday(selectedDate) {
            return .now
        }
        let calendar = Calendar.current
        let nowComponents = calendar.dateComponents([.hour, .minute, .second], from: .now)
        var target = calendar.dateComponents([.year, .month, .day], from: selectedDate)
        target.hour = nowComponents.hour
        target.minute = nowComponents.minute
        target.second = nowComponents.second
        return calendar.date(from: target) ?? selectedDate
    }

    // MARK: - Date Switcher

    private var dateSwitcherBar: some View {
        HStack {
            Button {
                HapticManager.selection()
                if let prev = Calendar.current.date(byAdding: .day, value: -1, to: selectedDate) {
                    withAnimation(.snappy) { selectedDate = prev }
                }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .frame(width: 34, height: 34)
                    .background(AppTheme.surfaceElevated)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)

            Spacer()

            Button {
                if !Calendar.current.isDateInToday(selectedDate) {
                    HapticManager.selection()
                    withAnimation(.snappy) { selectedDate = .now }
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "calendar")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.accent)
                    Text(dateTitle(for: selectedDate))
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(AppTheme.textPrimary)
                }
            }
            .buttonStyle(.plain)

            Spacer()

            Button {
                guard canGoNextDay else { return }
                HapticManager.selection()
                if let next = Calendar.current.date(byAdding: .day, value: 1, to: selectedDate) {
                    withAnimation(.snappy) {
                        selectedDate = next > .now ? .now : next
                    }
                }
            } label: {
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(canGoNextDay ? AppTheme.textPrimary : AppTheme.textSecondary.opacity(0.35))
                    .frame(width: 34, height: 34)
                    .background(AppTheme.surfaceElevated)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .disabled(!canGoNextDay)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(AppTheme.surface)
        .clipShape(Capsule())
        .overlay(Capsule().strokeBorder(AppTheme.border, lineWidth: 1))
    }

    // MARK: - Hero Calorie Ring + Macro Pill Bars (Cal AI style)

    private var heroCalorieMacroCard: some View {
        VStack(spacing: 18) {
            HStack(spacing: 20) {
                // Circular Calorie Ring
                ZStack {
                    Circle()
                        .stroke(AppTheme.surfaceElevated, lineWidth: 14)

                    Circle()
                        .trim(from: 0, to: calorieProgress)
                        .stroke(
                            AngularGradient(
                                colors: remainingCalories < 0
                                    ? [AppTheme.warning, AppTheme.danger]
                                    : [AppTheme.accent, Color(hex: "#64E89B"), AppTheme.accent],
                                center: .center
                            ),
                            style: StrokeStyle(lineWidth: 14, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .shadow(color: (remainingCalories < 0 ? AppTheme.danger : AppTheme.accent).opacity(0.35), radius: 8)
                        .animation(.spring(duration: 0.6), value: calorieProgress)

                    VStack(spacing: 2) {
                        Text("\(Int(round(abs(remainingCalories))))")
                            .font(.system(size: 28, weight: .bold).monospacedDigit())
                            .foregroundStyle(remainingCalories < 0 ? AppTheme.danger : AppTheme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                        Text(remainingCalories < 0 ? "dépassés" : "restants")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(remainingCalories < 0 ? AppTheme.danger : AppTheme.textSecondary)
                        Text("\(Int(round(totalCalories))) / \(Int(round(profile.targetCalories)))")
                            .font(.system(size: 10, weight: .medium).monospacedDigit())
                            .foregroundStyle(AppTheme.textSecondary)
                            .padding(.top, 2)
                    }
                }
                .frame(width: 138, height: 138)

                // 3 Horizontal Macro Pill Bars
                VStack(spacing: 12) {
                    macroBar(
                        title: "Protéines",
                        current: totalProtein,
                        target: profile.targetProteinG,
                        color: AppTheme.accentSecondary
                    )
                    macroBar(
                        title: "Glucides",
                        current: totalCarbs,
                        target: profile.targetCarbsG,
                        color: AppTheme.accent
                    )
                    macroBar(
                        title: "Lipides",
                        current: totalFat,
                        target: profile.targetFatG,
                        color: AppTheme.warning
                    )
                }
                .frame(maxWidth: .infinity)
            }

            Divider()
                .overlay(AppTheme.border)

            // Compact Sodium / Potassium row
            HStack(spacing: 12) {
                electrolyteMiniBar(
                    label: "Sodium",
                    icon: "drop.fill",
                    current: totalSodium,
                    target: profile.targetSodiumMg,
                    color: Color(hex: "#64D2FF")
                )
                electrolyteMiniBar(
                    label: "Potassium",
                    icon: "bolt.fill",
                    current: totalPotassium,
                    target: profile.targetPotassiumMg,
                    color: Color(hex: "#BF5AF2")
                )
            }
        }
        .ironCard(padding: 16)
    }

    private func macroBar(title: String, current: Double, target: Double, color: Color) -> some View {
        let ratio = target > 0 ? min(max(current / target, 0), 1.0) : 0
        return VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                Text("\(Int(round(current)))/\(Int(round(target)))g")
                    .font(.caption2.weight(.semibold).monospacedDigit())
                    .foregroundStyle(AppTheme.textSecondary)
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(AppTheme.surfaceElevated)
                    Capsule()
                        .fill(color)
                        .frame(width: max(ratio > 0 ? 8 : 0, proxy.size.width * ratio))
                        .animation(.spring(duration: 0.5), value: ratio)
                }
            }
            .frame(height: 8)
        }
    }

    private func electrolyteMiniBar(label: String, icon: String, current: Double, target: Double, color: Color) -> some View {
        let ratio = target > 0 ? min(max(current / target, 0), 1.0) : 0
        return VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(color)
                Text(label)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
                Spacer()
                Text("\(Int(round(current)))/\(Int(round(target))) mg")
                    .font(.system(size: 10, weight: .semibold).monospacedDigit())
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(AppTheme.surfaceElevated)
                    Capsule()
                        .fill(color.opacity(0.9))
                        .frame(width: max(ratio > 0 ? 6 : 0, proxy.size.width * ratio))
                }
            }
            .frame(height: 5)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Quick Action Bar

    private var quickActionBar: some View {
        HStack(spacing: 10) {
            quickActionButton(title: "Snap IA", icon: "camera.fill", tint: AppTheme.accent) {
                showPhotoSnapSheet = true
            }
            quickActionButton(title: "Scanner", icon: "barcode.viewfinder", tint: AppTheme.accentSecondary) {
                showBarcodeSheet = true
            }
            quickActionButton(title: "Recherche", icon: "magnifyingglass", tint: Color(hex: "#BF5AF2")) {
                showSearchSheet = true
            }
            quickActionButton(title: "Manuel", icon: "plus", tint: AppTheme.warning) {
                showAddManualSheet = true
            }
        }
    }

    private func quickActionButton(title: String, icon: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button {
            HapticManager.light()
            action()
        } label: {
            VStack(spacing: 7) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(tint.opacity(0.16))
                        .frame(width: 42, height: 42)
                    Image(systemName: icon)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(tint)
                }
                Text(title)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(AppTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(AppTheme.border, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Favorites 1-Tap Strip

    private var favoritesStripCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "star.fill")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(AppTheme.warning)
                    Text("FAVORIS · AJOUT 1-TAP")
                        .font(.caption.weight(.bold))
                        .tracking(0.8)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
                Button {
                    HapticManager.light()
                    showCreateFavoriteSheet = true
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "plus")
                        Text("Créer")
                    }
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(AppTheme.accent)
                }
                .buttonStyle(.plain)
            }

            if favorites.isEmpty {
                Button {
                    HapticManager.light()
                    showCreateFavoriteSheet = true
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "plus.circle.fill")
                            .foregroundStyle(AppTheme.accent)
                        Text("Enregistre tes repas récurrents pour les ajouter en 1 tap.")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                        Spacer()
                    }
                    .padding(12)
                    .background(AppTheme.surfaceElevated)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(favorites) { fav in
                            Button {
                                quickLogFavorite(fav)
                            } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack(spacing: 4) {
                                        Image(systemName: fav.mealSlot.icon)
                                            .font(.system(size: 10, weight: .semibold))
                                            .foregroundStyle(AppTheme.warning)
                                        Text("\(Int(round(fav.calories))) kcal")
                                            .font(.caption2.weight(.bold).monospacedDigit())
                                            .foregroundStyle(AppTheme.accent)
                                    }

                                    Text(fav.name)
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(AppTheme.textPrimary)
                                        .lineLimit(1)

                                    Text("P\(Int(round(fav.proteinG))) · G\(Int(round(fav.carbsG))) · L\(Int(round(fav.fatG)))")
                                        .font(.system(size: 10, weight: .medium).monospacedDigit())
                                        .foregroundStyle(AppTheme.textSecondary)
                                }
                                .frame(width: 138, alignment: .leading)
                                .padding(11)
                                .background(AppTheme.surfaceElevated)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .strokeBorder(AppTheme.border, lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button {
                                    quickLogFavorite(fav)
                                } label: {
                                    Label("Ajouter maintenant", systemImage: "plus.circle")
                                }
                                Button {
                                    editingFavorite = fav
                                } label: {
                                    Label("Modifier", systemImage: "pencil")
                                }
                                Button(role: .destructive) {
                                    deleteFavorite(fav)
                                } label: {
                                    Label("Supprimer", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
        }
        .ironCard()
    }

    // MARK: - Daily Meals History

    private var dailyMealsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("REPAS DU JOUR")
                    .font(.caption.weight(.bold))
                    .tracking(0.8)
                    .foregroundStyle(AppTheme.textSecondary)
                Spacer()
                Text("\(dayMeals.count) entrée\(dayMeals.count > 1 ? "s" : "")")
                    .font(.caption2.weight(.semibold).monospacedDigit())
                    .foregroundStyle(AppTheme.textSecondary)
            }

            if dayMeals.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "fork.knife.circle")
                        .font(.system(size: 36))
                        .foregroundStyle(AppTheme.textSecondary.opacity(0.6))
                    Text("Aucun repas enregistré ce jour")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("Utilise Snap IA, le scanner ou un favori pour démarrer.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
            } else {
                ForEach(MealSlot.allCases) { slot in
                    let slotMeals = dayMeals.filter { $0.mealSlot == slot }
                    if !slotMeals.isEmpty {
                        let slotKcal = slotMeals.reduce(0) { $0 + $1.calories }
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 6) {
                                Image(systemName: slot.icon)
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(AppTheme.accent)
                                Text(slot.rawValue)
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(AppTheme.textPrimary)
                                Spacer()
                                Text("\(Int(round(slotKcal))) kcal")
                                    .font(.caption.weight(.bold).monospacedDigit())
                                    .foregroundStyle(AppTheme.textSecondary)
                            }
                            .padding(.top, 2)

                            ForEach(slotMeals) { meal in
                                mealRow(meal)
                            }
                        }
                    }
                }
            }
        }
        .ironCard()
    }

    private func mealRow(_ meal: MealEntry) -> some View {
        HStack(spacing: 12) {
            // Photo thumbnail or slot icon
            if let data = meal.photoData, let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 48, height: 48)
                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(sourceColor(for: meal.source).opacity(0.14))
                        .frame(width: 48, height: 48)
                    Image(systemName: meal.source.icon)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(sourceColor(for: meal.source))
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(meal.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary)
                        .lineLimit(1)
                }

                HStack(spacing: 6) {
                    sourceBadge(for: meal)
                    Text("P\(Int(round(meal.proteinG))) · G\(Int(round(meal.carbsG))) · L\(Int(round(meal.fatG)))")
                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }

            Spacer(minLength: 6)

            VStack(alignment: .trailing, spacing: 3) {
                Text("\(Int(round(meal.calories)))")
                    .font(.subheadline.weight(.bold).monospacedDigit())
                    .foregroundStyle(AppTheme.textPrimary)
                Text("kcal")
                    .font(.system(size: 10))
                    .foregroundStyle(AppTheme.textSecondary)
            }

            Menu {
                Button {
                    HapticManager.light()
                    editingMeal = meal
                } label: {
                    Label("Modifier", systemImage: "pencil")
                }
                Button {
                    saveMealAsFavorite(meal)
                } label: {
                    Label("Sauver en favori", systemImage: "star")
                }
                Button(role: .destructive) {
                    deleteMeal(meal)
                } label: {
                    Label("Supprimer", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.textSecondary)
                    .frame(width: 28, height: 34)
                    .contentShape(Rectangle())
            }
        }
        .padding(10)
        .background(AppTheme.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        .contentShape(Rectangle())
        .onTapGesture {
            HapticManager.light()
            editingMeal = meal
        }
        .contextMenu {
            Button {
                editingMeal = meal
            } label: {
                Label("Modifier", systemImage: "pencil")
            }
            Button {
                saveMealAsFavorite(meal)
            } label: {
                Label("Sauver en favori", systemImage: "star")
            }
            Button(role: .destructive) {
                deleteMeal(meal)
            } label: {
                Label("Supprimer", systemImage: "trash")
            }
        }
    }

    private func sourceBadge(for meal: MealEntry) -> some View {
        let color = sourceColor(for: meal.source)
        let label = badgeText(for: meal)
        return Text(label)
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Capsule().fill(color.opacity(0.14)))
    }

    private func badgeText(for meal: MealEntry) -> String {
        switch meal.source {
        case .photoAI: return "IA"
        case .barcode: return "Code-barres"
        case .search:
            if meal.itemsSummary.localizedCaseInsensitiveContains("USDA") { return "USDA" }
            if meal.itemsSummary.localizedCaseInsensitiveContains("Open Food Facts") { return "OFF" }
            return "Recherche"
        case .manual: return "Manuel"
        case .favorite: return "Favori"
        }
    }

    private func sourceColor(for source: MealSource) -> Color {
        switch source {
        case .photoAI: return AppTheme.accent
        case .barcode: return AppTheme.accentSecondary
        case .search: return Color(hex: "#BF5AF2")
        case .manual: return AppTheme.textSecondary
        case .favorite: return AppTheme.warning
        }
    }

    // MARK: - Bodyweight Sparkline Card

    private var bodyweightSparklineCard: some View {
        let recentLogs = Array(bodyweightLogs.suffix(20))
        let latestWeight = recentLogs.last?.weightKg ?? profile.bodyweightKg
        let delta: Double? = recentLogs.count >= 2 ? (recentLogs.last!.weightKg - recentLogs.first!.weightKg) : nil

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("POIDS DE CORPS (PDC)")
                        .font(.caption.weight(.bold))
                        .tracking(0.8)
                        .foregroundStyle(AppTheme.textSecondary)
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(String(format: "%.1f kg", latestWeight))
                            .font(.title2.weight(.bold).monospacedDigit())
                            .foregroundStyle(AppTheme.textPrimary)
                        if let delta {
                            let sign = delta >= 0 ? "+" : ""
                            Text("\(sign)\(String(format: "%.1f", delta)) kg")
                                .font(.caption.weight(.bold).monospacedDigit())
                                .foregroundStyle(delta > 0.05 ? AppTheme.accent : (delta < -0.05 ? AppTheme.warning : AppTheme.textSecondary))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(AppTheme.surfaceElevated))
                        }
                    }
                }

                Spacer()

                Button {
                    HapticManager.light()
                    showAddBodyweightSheet = true
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "plus")
                        Text("Ajouter PDC")
                    }
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.background)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(AppTheme.accent))
                }
                .buttonStyle(.plain)
            }

            if recentLogs.count >= 2 {
                let minW = (recentLogs.map(\.weightKg).min() ?? latestWeight) - 0.8
                let maxW = (recentLogs.map(\.weightKg).max() ?? latestWeight) + 0.8

                Chart(recentLogs) { log in
                    AreaMark(
                        x: .value("Date", log.date),
                        yStart: .value("Base", minW),
                        yEnd: .value("Poids", log.weightKg)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [AppTheme.accent.opacity(0.28), AppTheme.accent.opacity(0.02)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .interpolationMethod(.catmullRom)

                    LineMark(
                        x: .value("Date", log.date),
                        y: .value("Poids", log.weightKg)
                    )
                    .foregroundStyle(AppTheme.accent)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .interpolationMethod(.catmullRom)

                    PointMark(
                        x: .value("Date", log.date),
                        y: .value("Poids", log.weightKg)
                    )
                    .foregroundStyle(AppTheme.accent)
                    .symbolSize(34)
                }
                .chartYScale(domain: minW...maxW)
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                        AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { _ in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                            .foregroundStyle(AppTheme.border)
                        AxisValueLabel()
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }
                .frame(height: 120)
            } else {
                Text("Ajoute au moins 2 pesées pour visualiser la courbe de progression.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                    .padding(.vertical, 10)
            }
        }
        .ironCard()
    }

    // MARK: - Toast

    private func toastOverlay(_ message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(AppTheme.accent)
            Text(message)
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.textPrimary)
                .lineLimit(1)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(
            Capsule()
                .fill(AppTheme.surfaceElevated)
                .shadow(color: .black.opacity(0.45), radius: 10, y: 4)
        )
        .overlay(Capsule().strokeBorder(AppTheme.accent.opacity(0.45), lineWidth: 1))
    }

    private func showToast(_ message: String) {
        toastTask?.cancel()
        withAnimation(.spring(duration: 0.3)) {
            toastMessage = message
        }
        toastTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(2.2))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                toastMessage = nil
            }
        }
    }

    // MARK: - Actions

    private func quickLogFavorite(_ fav: FavoriteMeal) {
        let entry = MealEntry(
            name: fav.name,
            itemsSummary: fav.itemsSummary,
            calories: fav.calories,
            proteinG: fav.proteinG,
            carbsG: fav.carbsG,
            fatG: fav.fatG,
            sodiumMg: fav.sodiumMg,
            potassiumMg: fav.potassiumMg,
            servingGrams: fav.defaultGrams,
            source: .favorite,
            mealSlot: fav.mealSlot,
            photoData: nil,
            date: dateForNewEntry
        )
        modelContext.insert(entry)
        try? modelContext.save()
        IronTrackBackupManager.scheduleAutoBackup(context: modelContext)
        HapticManager.success()
        showToast("Ajouté : \(fav.name)")
    }

    private func saveMealAsFavorite(_ meal: MealEntry) {
        let favorite = FavoriteMeal(
            name: meal.name,
            itemsSummary: meal.itemsSummary,
            calories: meal.calories,
            proteinG: meal.proteinG,
            carbsG: meal.carbsG,
            fatG: meal.fatG,
            sodiumMg: meal.sodiumMg,
            potassiumMg: meal.potassiumMg,
            defaultGrams: max(1, meal.servingGrams),
            mealSlot: meal.mealSlot
        )
        modelContext.insert(favorite)
        try? modelContext.save()
        IronTrackBackupManager.scheduleAutoBackup(context: modelContext)
        HapticManager.success()
        showToast("Sauvé en favori : \(meal.name)")
    }

    private func deleteMeal(_ meal: MealEntry) {
        modelContext.delete(meal)
        try? modelContext.save()
        IronTrackBackupManager.scheduleAutoBackup(context: modelContext)
        HapticManager.warning()
        showToast("Repas supprimé")
    }

    private func deleteFavorite(_ fav: FavoriteMeal) {
        modelContext.delete(fav)
        try? modelContext.save()
        IronTrackBackupManager.scheduleAutoBackup(context: modelContext)
        HapticManager.warning()
        showToast("Favori supprimé")
    }

    private func dateTitle(for date: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(date) { return "Aujourd'hui" }
        if cal.isDateInYesterday(date) { return "Hier" }
        let formatted = date.formatted(.dateTime.weekday(.abbreviated).day().month(.wide).locale(Locale(identifier: "fr_FR")))
        return formatted.prefix(1).uppercased() + formatted.dropFirst()
    }
}

// MARK: - Nutrition Goal Sheet

struct NutritionGoalSheet: View {
    @Environment(\.dismiss) private var dismiss

    private var profile: UserProfileStore { UserProfileStore.shared }

    @State private var selectedGoal: NutritionGoal = .surplus
    @State private var caloriesText: String = ""
    @State private var proteinText: String = ""
    @State private var carbsText: String = ""
    @State private var fatText: String = ""
    @State private var sodiumText: String = ""
    @State private var potassiumText: String = ""

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        goalPickerCard
                        autoCalculateCard
                        targetsCard
                        saveButton
                    }
                    .padding(16)
                    .padding(.bottom, 24)
                }
            }
            .navigationTitle("Objectif Nutritionnel")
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
            .onAppear(perform: loadFromProfile)
        }
        .preferredColorScheme(.dark)
    }

    private var goalPickerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("OBJECTIF ACTUEL")
                .font(.caption.weight(.bold))
                .tracking(0.8)
                .foregroundStyle(AppTheme.textSecondary)

            VStack(spacing: 8) {
                ForEach(NutritionGoal.allCases) { goal in
                    let isSelected = selectedGoal == goal
                    Button {
                        HapticManager.selection()
                        withAnimation(.snappy) { selectedGoal = goal }
                    } label: {
                        HStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill((isSelected ? AppTheme.accent : AppTheme.surfaceElevated).opacity(isSelected ? 0.2 : 1))
                                    .frame(width: 40, height: 40)
                                Image(systemName: goal.icon)
                                    .foregroundStyle(isSelected ? AppTheme.accent : AppTheme.textSecondary)
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text(goal.rawValue)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(AppTheme.textPrimary)
                                Text(goal.descriptionFR)
                                    .font(.caption2)
                                    .foregroundStyle(AppTheme.textSecondary)
                            }

                            Spacer()

                            if isSelected {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(AppTheme.accent)
                            }
                        }
                        .padding(12)
                        .background(AppTheme.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .strokeBorder(isSelected ? AppTheme.accent : AppTheme.border, lineWidth: isSelected ? 1.5 : 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .ironCard()
    }

    private var autoCalculateCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("CALCUL AUTOMATIQUE")
                        .font(.caption.weight(.bold))
                        .tracking(0.8)
                        .foregroundStyle(AppTheme.textSecondary)
                    Text("\(String(format: "%.1f", profile.bodyweightKg)) kg · \(Int(profile.heightCm)) cm · \(profile.age) ans · \(profile.sex.rawValue)")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
            }

            Button {
                HapticManager.success()
                profile.nutritionGoal = selectedGoal
                profile.applyAutoNutritionTargets()
                loadFromProfile()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "wand.and.stars")
                    Text("Calculer auto (Mifflin-St Jeor)")
                        .fontWeight(.bold)
                }
                .font(.subheadline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .foregroundStyle(AppTheme.accent)
                .background(AppTheme.accent.opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(AppTheme.accent.opacity(0.4), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
        }
        .ironCard()
    }

    private var targetsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("CIBLES QUOTIDIENNES")
                .font(.caption.weight(.bold))
                .tracking(0.8)
                .foregroundStyle(AppTheme.textSecondary)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                targetField("Calories", unit: "kcal", text: $caloriesText, color: AppTheme.accent)
                targetField("Protéines", unit: "g", text: $proteinText, color: AppTheme.accentSecondary)
                targetField("Glucides", unit: "g", text: $carbsText, color: AppTheme.accent)
                targetField("Lipides", unit: "g", text: $fatText, color: AppTheme.warning)
                targetField("Sodium", unit: "mg", text: $sodiumText, color: Color(hex: "#64D2FF"))
                targetField("Potassium", unit: "mg", text: $potassiumText, color: Color(hex: "#BF5AF2"))
            }
        }
        .ironCard()
    }

    private func targetField(_ title: String, unit: String, text: Binding<String>, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 5) {
                Circle().fill(color).frame(width: 6, height: 6)
                Text(title)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(AppTheme.textSecondary)
            }
            HStack {
                TextField("0", text: text)
                    .keyboardType(.decimalPad)
                    .font(.headline.weight(.bold).monospacedDigit())
                    .foregroundStyle(AppTheme.textPrimary)
                Text(unit)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
            }
            .padding(10)
            .background(AppTheme.surfaceElevated)
            .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(AppTheme.border, lineWidth: 1)
            )
        }
    }

    private var saveButton: some View {
        Button {
            saveTargets()
        } label: {
            Text("Enregistrer les objectifs")
                .fontWeight(.bold)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .foregroundStyle(AppTheme.background)
                .background(AppTheme.accent)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func loadFromProfile() {
        selectedGoal = profile.nutritionGoal
        caloriesText = formatCleanNumber(round(profile.targetCalories))
        proteinText = formatCleanNumber(round(profile.targetProteinG))
        carbsText = formatCleanNumber(round(profile.targetCarbsG))
        fatText = formatCleanNumber(round(profile.targetFatG))
        sodiumText = formatCleanNumber(round(profile.targetSodiumMg))
        potassiumText = formatCleanNumber(round(profile.targetPotassiumMg))
    }

    private func saveTargets() {
        profile.nutritionGoal = selectedGoal
        profile.targetCalories = min(max(parseNumber(caloriesText), 1000.0), 8000.0)
        profile.targetProteinG = min(max(parseNumber(proteinText), 30.0), 500.0)
        profile.targetCarbsG = min(max(parseNumber(carbsText), 0.0), 1200.0)
        profile.targetFatG = min(max(parseNumber(fatText), 20.0), 300.0)
        profile.targetSodiumMg = min(max(parseNumber(sodiumText), 500.0), 8000.0)
        profile.targetPotassiumMg = min(max(parseNumber(potassiumText), 500.0), 10000.0)
        HapticManager.success()
        dismiss()
    }
}

// MARK: - Add Bodyweight Sheet

struct AddBodyweightSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    var onSaved: ((String) -> Void)? = nil

    @State private var weightText: String = ""
    @State private var date: Date = .now
    @State private var note: String = ""

    private var profile: UserProfileStore { UserProfileStore.shared }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()

                VStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("NOUVELLE PESÉE")
                            .font(.caption.weight(.bold))
                            .tracking(0.8)
                            .foregroundStyle(AppTheme.textSecondary)

                        HStack {
                            TextField("75.0", text: $weightText)
                                .keyboardType(.decimalPad)
                                .font(.system(size: 36, weight: .bold).monospacedDigit())
                                .foregroundStyle(AppTheme.textPrimary)
                            Text("kg")
                                .font(.title2.weight(.semibold))
                                .foregroundStyle(AppTheme.accent)
                        }
                        .padding(14)
                        .background(AppTheme.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(AppTheme.accent.opacity(0.6), lineWidth: 1.5)
                        )

                        DatePicker("Date", selection: $date, displayedComponents: .date)
                            .tint(AppTheme.accent)
                            .foregroundStyle(AppTheme.textPrimary)

                        TextField("Note optionnelle (ex: à jeun)", text: $note)
                            .padding(12)
                            .background(AppTheme.surfaceElevated)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .foregroundStyle(AppTheme.textPrimary)
                    }
                    .ironCard()

                    Button {
                        saveWeight()
                    } label: {
                        Text("Enregistrer la pesée")
                            .fontWeight(.bold)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .foregroundStyle(AppTheme.background)
                            .background(AppTheme.accent)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Spacer()
                }
                .padding(16)
            }
            .navigationTitle("Ajouter PDC")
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
            }
            .onAppear {
                weightText = String(format: "%.1f", profile.bodyweightKg)
            }
        }
        .preferredColorScheme(.dark)
    }

    private func saveWeight() {
        let value = parseNumber(weightText)
        guard value >= 30 && value <= 250 else {
            HapticManager.error()
            return
        }
        let log = BodyweightLog(
            weightKg: value,
            date: date,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        modelContext.insert(log)
        profile.bodyweightKg = value
        try? modelContext.save()
        IronTrackBackupManager.scheduleAutoBackup(context: modelContext)
        HapticManager.success()
        onSaved?("PDC enregistré : \(String(format: "%.1f", value)) kg")
        dismiss()
    }
}
