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
    }

    private let defaults: UserDefaults

    var bodyweightKg: Double {
        didSet {
            let clamped = min(max(bodyweightKg, 30.0), 250.0)
            if clamped != bodyweightKg {
                bodyweightKg = clamped
                return
            }
            defaults.set(bodyweightKg, forKey: Keys.bodyweightKg)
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
        }
    }

    var sex: BiologicalSex {
        didSet {
            defaults.set(sex.rawValue, forKey: Keys.sex)
        }
    }

    var bmi: Double {
        let heightMeters = heightCm / 100.0
        guard heightMeters > 0 else { return 0 }
        return bodyweightKg / (heightMeters * heightMeters)
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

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
    }
}
