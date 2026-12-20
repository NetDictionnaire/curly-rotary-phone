import Foundation
import SwiftData

enum NutritionGoal: String, Codable, CaseIterable, Identifiable {
    case surplus = "Surplus"
    case maintenance = "Maintien"
    case cut = "Sèche"

    var id: String { rawValue }

    var deltaKcal: Double {
        switch self {
        case .surplus: return 300
        case .maintenance: return 0
        case .cut: return -400
        }
    }

    var icon: String {
        switch self {
        case .surplus: return "arrow.up.right.circle.fill"
        case .maintenance: return "equal.circle.fill"
        case .cut: return "arrow.down.right.circle.fill"
        }
    }

    var descriptionFR: String {
        switch self {
        case .surplus: return "+300 kcal/j pour prendre du muscle et progresser."
        case .maintenance: return "Apport équilibré pour stabiliser ton poids."
        case .cut: return "-400 kcal/j pour sécher en préservant la masse maigre."
        }
    }
}

enum MealSource: String, Codable, CaseIterable, Identifiable {
    case photoAI = "Photo IA"
    case barcode = "Code-barres"
    case search = "Recherche"
    case manual = "Manuel"
    case favorite = "Favori"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .photoAI: return "sparkles"
        case .barcode: return "barcode.viewfinder"
        case .search: return "magnifyingglass"
        case .manual: return "square.and.pencil"
        case .favorite: return "star.fill"
        }
    }
}

enum MealSlot: String, Codable, CaseIterable, Identifiable {
    case breakfast = "Petit-déj"
    case lunch = "Déjeuner"
    case dinner = "Dîner"
    case snack = "Collation"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .breakfast: return "sunrise.fill"
        case .lunch: return "sun.max.fill"
        case .dinner: return "moon.stars.fill"
        case .snack: return "bolt.fill"
        }
    }
}

@Model
final class MealEntry {
    var id: UUID
    var name: String
    var itemsSummary: String
    var calories: Double
    var proteinG: Double
    var carbsG: Double
    var fatG: Double
    var sodiumMg: Double
    var potassiumMg: Double
    var servingGrams: Double
    var sourceRaw: String
    var mealSlotRaw: String
    @Attribute(.externalStorage) var photoData: Data?
    var date: Date

    var source: MealSource {
        get { MealSource(rawValue: sourceRaw) ?? .manual }
        set { sourceRaw = newValue.rawValue }
    }

    var mealSlot: MealSlot {
        get { MealSlot(rawValue: mealSlotRaw) ?? .lunch }
        set { mealSlotRaw = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        name: String,
        itemsSummary: String = "",
        calories: Double,
        proteinG: Double,
        carbsG: Double,
        fatG: Double,
        sodiumMg: Double = 0,
        potassiumMg: Double = 0,
        servingGrams: Double = 100,
        source: MealSource = .manual,
        mealSlot: MealSlot = .lunch,
        photoData: Data? = nil,
        date: Date = .now
    ) {
        self.id = id
        self.name = name
        self.itemsSummary = itemsSummary
        self.calories = calories
        self.proteinG = proteinG
        self.carbsG = carbsG
        self.fatG = fatG
        self.sodiumMg = sodiumMg
        self.potassiumMg = potassiumMg
        self.servingGrams = servingGrams
        self.sourceRaw = source.rawValue
        self.mealSlotRaw = mealSlot.rawValue
        self.photoData = photoData
        self.date = date
    }
}

@Model
final class FavoriteMeal {
    var id: UUID
    var name: String
    var itemsSummary: String
    var calories: Double
    var proteinG: Double
    var carbsG: Double
    var fatG: Double
    var sodiumMg: Double
    var potassiumMg: Double
    var defaultGrams: Double
    var mealSlotRaw: String
    var createdAt: Date

    var mealSlot: MealSlot {
        get { MealSlot(rawValue: mealSlotRaw) ?? .lunch }
        set { mealSlotRaw = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        name: String,
        itemsSummary: String = "",
        calories: Double,
        proteinG: Double,
        carbsG: Double,
        fatG: Double,
        sodiumMg: Double = 0,
        potassiumMg: Double = 0,
        defaultGrams: Double = 100,
        mealSlot: MealSlot = .lunch,
        createdAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.itemsSummary = itemsSummary
        self.calories = calories
        self.proteinG = proteinG
        self.carbsG = carbsG
        self.fatG = fatG
        self.sodiumMg = sodiumMg
        self.potassiumMg = potassiumMg
        self.defaultGrams = defaultGrams
        self.mealSlotRaw = mealSlot.rawValue
        self.createdAt = createdAt
    }
}

@Model
final class BodyweightLog {
    var id: UUID
    var weightKg: Double
    var date: Date
    var note: String

    init(
        id: UUID = UUID(),
        weightKg: Double,
        date: Date = .now,
        note: String = ""
    ) {
        self.id = id
        self.weightKg = weightKg
        self.date = date
        self.note = note
    }
}

@Model
final class WeeklyAIReport {
    var id: UUID
    var weekStart: Date
    var weekEnd: Date
    var createdAt: Date
    var modelUsed: String
    var markdownContent: String
    var statsSnapshotSummary: String

    init(
        id: UUID = UUID(),
        weekStart: Date,
        weekEnd: Date,
        createdAt: Date = .now,
        modelUsed: String,
        markdownContent: String,
        statsSnapshotSummary: String = ""
    ) {
        self.id = id
        self.weekStart = weekStart
        self.weekEnd = weekEnd
        self.createdAt = createdAt
        self.modelUsed = modelUsed
        self.markdownContent = markdownContent
        self.statsSnapshotSummary = statsSnapshotSummary
    }
}
