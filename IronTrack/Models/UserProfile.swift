import Foundation
import Observation

enum BiologicalSex: String, CaseIterable, Identifiable, Codable {
    case male = "Homme"
    case female = "Femme"

    var id: String { rawValue }
}

@Observable
final class UserProfileStore {
    static let shared = UserProfileStore()

    private enum Keys {
        static let bodyweightKg = "profile_bodyweight_kg"
        static let heightCm = "profile_height_cm"
        static let age = "profile_age"
        static let sex = "profile_sex"
        static let nutritionGoal = "profile_nutrition_goal"
        static let targetCalories = "profile_target_calories"
        static let targetProteinG = "profile_target_protein_g"
        static let targetCarbsG = "profile_target_carbs_g"
        static let targetFatG = "profile_target_fat_g"
        static let targetSodiumMg = "profile_target_sodium_mg"
        static let targetPotassiumMg = "profile_target_potassium_mg"
        static let geminiModel = "profile_gemini_model"
    }

    private let defaults: UserDefaults
    private var isLoading = false

    private struct StoredPreferences: Codable {
        var bodyweightKg: Double
        var heightCm: Double
        var age: Int
        var sexRaw: String
        var nutritionGoalRaw: String
        var targetCalories: Double
        var targetProteinG: Double
        var targetCarbsG: Double
        var targetFatG: Double
        var targetSodiumMg: Double
        var targetPotassiumMg: Double
        var geminiModel: String
    }

    var bodyweightKg: Double {
        didSet {
            let clamped = min(max(bodyweightKg, 30.0), 250.0)
            if clamped != bodyweightKg {
                bodyweightKg = clamped
                return
            }
            defaults.set(bodyweightKg, forKey: Keys.bodyweightKg)
            persistToFileIfReady()
        }
    }

    var heightCm: Double {
        didSet {
            let clamped = min(max(heightCm, 120.0), 230.0)
            if clamped != heightCm {
                heightCm = clamped
                return
            }
            defaults.set(heightCm, forKey: Keys.heightCm)
            persistToFileIfReady()
        }
    }

    var age: Int {
        didSet {
            let clamped = min(max(age, 13), 99)
            if clamped != age {
                age = clamped
                return
            }
            defaults.set(age, forKey: Keys.age)
            persistToFileIfReady()
        }
    }

    var sex: BiologicalSex {
        didSet {
            defaults.set(sex.rawValue, forKey: Keys.sex)
            persistToFileIfReady()
        }
    }

    var nutritionGoal: NutritionGoal {
        didSet {
            defaults.set(nutritionGoal.rawValue, forKey: Keys.nutritionGoal)
            persistToFileIfReady()
        }
    }

    var targetCalories: Double {
        didSet {
            let clamped = min(max(targetCalories, 1000.0), 8000.0)
            if clamped != targetCalories {
                targetCalories = clamped
                return
            }
            defaults.set(targetCalories, forKey: Keys.targetCalories)
            persistToFileIfReady()
        }
    }

    var targetProteinG: Double {
        didSet {
            let clamped = min(max(targetProteinG, 30.0), 500.0)
            if clamped != targetProteinG {
                targetProteinG = clamped
                return
            }
            defaults.set(targetProteinG, forKey: Keys.targetProteinG)
            persistToFileIfReady()
        }
    }

    var targetCarbsG: Double {
        didSet {
            let clamped = min(max(targetCarbsG, 0.0), 1200.0)
            if clamped != targetCarbsG {
                targetCarbsG = clamped
                return
            }
            defaults.set(targetCarbsG, forKey: Keys.targetCarbsG)
            persistToFileIfReady()
        }
    }

    var targetFatG: Double {
        didSet {
            let clamped = min(max(targetFatG, 20.0), 300.0)
            if clamped != targetFatG {
                targetFatG = clamped
                return
            }
            defaults.set(targetFatG, forKey: Keys.targetFatG)
            persistToFileIfReady()
        }
    }

    var targetSodiumMg: Double {
        didSet {
            let clamped = min(max(targetSodiumMg, 500.0), 8000.0)
            if clamped != targetSodiumMg {
                targetSodiumMg = clamped
                return
            }
            defaults.set(targetSodiumMg, forKey: Keys.targetSodiumMg)
            persistToFileIfReady()
        }
    }

    var targetPotassiumMg: Double {
        didSet {
            let clamped = min(max(targetPotassiumMg, 500.0), 10000.0)
            if clamped != targetPotassiumMg {
                targetPotassiumMg = clamped
                return
            }
            defaults.set(targetPotassiumMg, forKey: Keys.targetPotassiumMg)
            persistToFileIfReady()
        }
    }

    var geminiModel: String {
        didSet {
            let trimmed = geminiModel.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty {
                geminiModel = "gemini-2.5-flash"
                return
            }
            defaults.set(trimmed, forKey: Keys.geminiModel)
            persistToFileIfReady()
        }
    }

    var bmi: Double {
        let heightMeters = heightCm / 100.0
        guard heightMeters > 0 else { return 0 }
        return bodyweightKg / (heightMeters * heightMeters)
    }

    func applyAutoNutritionTargets() {
        let sexOffset = sex == .male ? 5.0 : -161.0
        let bmr = 10.0 * bodyweightKg + 6.25 * heightCm - 5.0 * Double(age) + sexOffset
        let tdee = bmr * 1.55
        let goalCalories = max(1200.0, ((tdee + nutritionGoal.deltaKcal) / 10.0).rounded() * 10.0)

        let protein = (bodyweightKg * 2.0).rounded()
        let fat = (bodyweightKg * 0.9).rounded()
        let remainingKcal = max(0.0, goalCalories - protein * 4.0 - fat * 9.0)
        let carbs = (remainingKcal / 4.0).rounded()

        targetCalories = goalCalories
        targetProteinG = protein
        targetFatG = fat
        targetCarbsG = carbs
        targetSodiumMg = 2300.0
        targetPotassiumMg = 3500.0
    }

    func applyBackup(_ dto: IronTrackProfileDTO) {
        isLoading = true
        bodyweightKg = min(max(dto.bodyweightKg, 30.0), 250.0)
        heightCm = min(max(dto.heightCm, 120.0), 230.0)
        age = min(max(dto.age, 13), 99)
        sex = BiologicalSex(rawValue: dto.sexRaw) ?? .male
        nutritionGoal = NutritionGoal(rawValue: dto.nutritionGoalRaw) ?? .surplus
        targetCalories = min(max(dto.targetCalories, 1000.0), 8000.0)
        targetProteinG = min(max(dto.targetProteinG, 30.0), 500.0)
        targetCarbsG = min(max(dto.targetCarbsG, 0.0), 1200.0)
        targetFatG = min(max(dto.targetFatG, 20.0), 300.0)
        targetSodiumMg = min(max(dto.targetSodiumMg, 500.0), 8000.0)
        targetPotassiumMg = min(max(dto.targetPotassiumMg, 500.0), 10000.0)
        let trimmedModel = dto.geminiModel.trimmingCharacters(in: .whitespacesAndNewlines)
        geminiModel = trimmedModel.isEmpty ? "gemini-2.5-flash" : trimmedModel
        isLoading = false
        persistToFile()
    }

    private func persistToFileIfReady() {
        guard !isLoading else { return }
        persistToFile()
    }

    private func persistToFile() {
        let payload = StoredPreferences(
            bodyweightKg: bodyweightKg,
            heightCm: heightCm,
            age: age,
            sexRaw: sex.rawValue,
            nutritionGoalRaw: nutritionGoal.rawValue,
            targetCalories: targetCalories,
            targetProteinG: targetProteinG,
            targetCarbsG: targetCarbsG,
            targetFatG: targetFatG,
            targetSodiumMg: targetSodiumMg,
            targetPotassiumMg: targetPotassiumMg,
            geminiModel: geminiModel
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(payload) else { return }
        try? data.write(to: IronTrackBackupManager.preferencesURL, options: .atomic)
    }

    private static func loadFromFile() -> StoredPreferences? {
        guard let data = try? Data(contentsOf: IronTrackBackupManager.preferencesURL) else { return nil }
        return try? JSONDecoder().decode(StoredPreferences.self, from: data)
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.isLoading = true

        if let stored = Self.loadFromFile() {
            self.bodyweightKg = min(max(stored.bodyweightKg, 30.0), 250.0)
            self.heightCm = min(max(stored.heightCm, 120.0), 230.0)
            self.age = min(max(stored.age, 13), 99)
            self.sex = BiologicalSex(rawValue: stored.sexRaw) ?? .male
            self.nutritionGoal = NutritionGoal(rawValue: stored.nutritionGoalRaw) ?? .surplus
            self.targetCalories = min(max(stored.targetCalories, 1000.0), 8000.0)
            self.targetProteinG = min(max(stored.targetProteinG, 30.0), 500.0)
            self.targetCarbsG = min(max(stored.targetCarbsG, 0.0), 1200.0)
            self.targetFatG = min(max(stored.targetFatG, 20.0), 300.0)
            self.targetSodiumMg = min(max(stored.targetSodiumMg, 500.0), 8000.0)
            self.targetPotassiumMg = min(max(stored.targetPotassiumMg, 500.0), 10000.0)
            let trimmedModel = stored.geminiModel.trimmingCharacters(in: .whitespacesAndNewlines)
            self.geminiModel = trimmedModel.isEmpty ? "gemini-2.5-flash" : trimmedModel
        } else {
            let storedBW = defaults.object(forKey: Keys.bodyweightKg) as? Double
            self.bodyweightKg = min(max(storedBW ?? 75.0, 30.0), 250.0)

            let storedHeight = defaults.object(forKey: Keys.heightCm) as? Double
            self.heightCm = min(max(storedHeight ?? 178.0, 120.0), 230.0)

            let storedAge = defaults.object(forKey: Keys.age) as? Int
            self.age = min(max(storedAge ?? 22, 13), 99)

            if let rawSex = defaults.string(forKey: Keys.sex),
               let parsedSex = BiologicalSex(rawValue: rawSex) {
                self.sex = parsedSex
            } else {
                self.sex = .male
            }

            if let rawGoal = defaults.string(forKey: Keys.nutritionGoal),
               let parsedGoal = NutritionGoal(rawValue: rawGoal) {
                self.nutritionGoal = parsedGoal
            } else {
                self.nutritionGoal = .surplus
            }

            let storedCals = defaults.object(forKey: Keys.targetCalories) as? Double
            self.targetCalories = min(max(storedCals ?? 2800.0, 1000.0), 8000.0)

            let storedProtein = defaults.object(forKey: Keys.targetProteinG) as? Double
            self.targetProteinG = min(max(storedProtein ?? 150.0, 30.0), 500.0)

            let storedCarbs = defaults.object(forKey: Keys.targetCarbsG) as? Double
            self.targetCarbsG = min(max(storedCarbs ?? 350.0, 0.0), 1200.0)

            let storedFat = defaults.object(forKey: Keys.targetFatG) as? Double
            self.targetFatG = min(max(storedFat ?? 80.0, 20.0), 300.0)

            let storedSodium = defaults.object(forKey: Keys.targetSodiumMg) as? Double
            self.targetSodiumMg = min(max(storedSodium ?? 2300.0, 500.0), 8000.0)

            let storedPotassium = defaults.object(forKey: Keys.targetPotassiumMg) as? Double
            self.targetPotassiumMg = min(max(storedPotassium ?? 3500.0, 500.0), 10000.0)

            let storedModel = defaults.string(forKey: Keys.geminiModel)?
                .trimmingCharacters(in: .whitespacesAndNewlines)
            self.geminiModel = (storedModel?.isEmpty == false) ? storedModel! : "gemini-2.5-flash"
        }

        self.isLoading = false
        // Migrate/mirror immediately into isolated Documents/IronTrackData/preferences.json.
        persistToFile()
    }
}
