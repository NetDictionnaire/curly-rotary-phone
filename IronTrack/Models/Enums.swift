import Foundation

enum MuscleGroup: String, Codable, CaseIterable, Identifiable {
    case chest = "Pecs"
    case back = "Dos"
    case shoulders = "Épaules"
    case arms = "Bras"
    case legs = "Jambes"
    case abs = "Abdos"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .chest: return "figure.strengthtraining.traditional"
        case .back: return "figure.rowing"
        case .shoulders: return "figure.arms.open"
        case .arms: return "dumbbell.fill"
        case .legs: return "figure.run"
        case .abs: return "figure.core.training"
        }
    }

    var colorHex: String {
        switch self {
        case .chest: return "#FF5E5B"
        case .back: return "#4F8CFF"
        case .shoulders: return "#FF9F0A"
        case .arms: return "#BF5AF2"
        case .legs: return "#30D158"
        case .abs: return "#64D2FF"
        }
    }
}

enum Equipment: String, Codable, CaseIterable, Identifiable {
    case barbell = "Barre"
    case dumbbell = "Haltères"
    case cable = "Poulie"
    case machine = "Machine"
    case bodyweight = "Poids du corps"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .barbell: return "figure.strengthtraining.traditional"
        case .dumbbell: return "dumbbell.fill"
        case .cable: return "cable.connector.horizontal"
        case .machine: return "gearshape.fill"
        case .bodyweight: return "figure.stand"
        }
    }
}

enum SetType: String, Codable, CaseIterable, Identifiable {
    case warmup = "Échauffement"
    case working = "Travail"
    case dropSet = "Drop set"
    case failure = "Échec"

    var id: String { rawValue }

    var badge: String {
        switch self {
        case .warmup: return "Échauf."
        case .working: return "Travail"
        case .dropSet: return "Drop"
        case .failure: return "Échec"
        }
    }

    var shortCode: String {
        switch self {
        case .warmup: return "E"
        case .working: return "T"
        case .dropSet: return "D"
        case .failure: return "É"
        }
    }
}

enum ProgressionMetric: String, Codable, CaseIterable, Identifiable {
    case maxWeight = "Poids max"
    case estimated1RM = "1RM estimé"
    case totalVolume = "Volume total"
    case bestSet = "Meilleur set"

    var id: String { rawValue }
}

enum OneRMFormula: String, Codable, CaseIterable, Identifiable {
    case epley = "Epley"
    case brzycki = "Brzycki"

    var id: String { rawValue }
}
