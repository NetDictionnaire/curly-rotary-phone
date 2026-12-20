import Foundation

enum ExerciseSearch {
    private static let frLocale = Locale(identifier: "fr_FR")

    static func normalize(_ text: String) -> String {
        let folded = text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: frLocale)
            .lowercased()

        var scalars: [UnicodeScalar] = []
        scalars.reserveCapacity(folded.unicodeScalars.count)

        var previousWasSpace = true
        for scalar in folded.unicodeScalars {
            if CharacterSet.alphanumerics.contains(scalar) {
                scalars.append(scalar)
                previousWasSpace = false
            } else if !previousWasSpace {
                scalars.append(" ")
                previousWasSpace = true
            }
        }

        if let last = scalars.last, last == " " {
            scalars.removeLast()
        }

        return String(String.UnicodeScalarView(scalars))
    }

    static func levenshtein(_ a: String, _ b: String) -> Int {
        if a == b { return 0 }
        let s = Array(a)
        let t = Array(b)
        if s.isEmpty { return t.count }
        if t.isEmpty { return s.count }

        var previous = Array(0...t.count)
        var current = Array(repeating: 0, count: t.count + 1)

        for i in 1...s.count {
            current[0] = i
            for j in 1...t.count {
                let cost = s[i - 1] == t[j - 1] ? 0 : 1
                current[j] = min(
                    previous[j] + 1,
                    current[j - 1] + 1,
                    previous[j - 1] + cost
                )
            }
            swap(&previous, &current)
        }

        return previous[t.count]
    }

    static func score(exercise: Exercise, query: String, aliases: [String]) -> Int? {
        let normalizedQuery = normalize(query)
        guard !normalizedQuery.isEmpty else { return 0 }

        let queryTokens = normalizedQuery.split(separator: " ").map(String.init)
        guard !queryTokens.isEmpty else { return 0 }

        let normName = normalize(exercise.name)
        let nameTokens = normName.split(separator: " ").map(String.init)

        let normAliases = aliases.map(normalize).filter { !$0.isEmpty }
        let aliasTokens = normAliases.flatMap { $0.split(separator: " ").map(String.init) }

        let primaryMetaTokens = muscleKeywords(for: exercise.primaryMuscle)
            + equipmentKeywords(for: exercise.equipment)
        let secondaryMetaTokens = exercise.secondaryMuscles.flatMap { muscleKeywords(for: $0) }

        var totalScore = 0

        // Word-order independent token check: every query token must match somewhere.
        for qToken in queryTokens {
            let bestTokenScore = max(
                bestMatchScore(qToken: qToken, in: nameTokens, exact: 40, prefix: 28, substring: 18, fuzzyBase: 14),
                bestMatchScore(qToken: qToken, in: aliasTokens, exact: 32, prefix: 22, substring: 14, fuzzyBase: 11),
                bestMatchScore(qToken: qToken, in: primaryMetaTokens, exact: 18, prefix: 12, substring: 8, fuzzyBase: 6),
                bestMatchScore(qToken: qToken, in: secondaryMetaTokens, exact: 10, prefix: 7, substring: 5, fuzzyBase: 4)
            )
            guard bestTokenScore > 0 else { return nil }
            totalScore += bestTokenScore
        }

        // Phrase bonuses on full name & aliases.
        if normName == normalizedQuery {
            totalScore += 200
        } else if normName.hasPrefix(normalizedQuery) {
            totalScore += 120
        } else if normName.contains(normalizedQuery) {
            totalScore += 80
        }

        var aliasBonus = 0
        for alias in normAliases {
            if alias == normalizedQuery {
                aliasBonus = max(aliasBonus, 160)
            } else if alias.hasPrefix(normalizedQuery) {
                aliasBonus = max(aliasBonus, 100)
            } else if alias.contains(normalizedQuery) {
                aliasBonus = max(aliasBonus, 65)
            }
        }
        totalScore += aliasBonus

        if exercise.isTrending {
            totalScore += 2
        }

        return totalScore
    }

    static func filterAndSort(
        _ exercises: [Exercise],
        query: String,
        aliasesProvider: (String) -> [String]
    ) -> [Exercise] {
        let normalizedQuery = normalize(query)
        guard !normalizedQuery.isEmpty else { return exercises }

        return exercises
            .compactMap { exercise -> (exercise: Exercise, score: Int)? in
                guard let matchScore = score(
                    exercise: exercise,
                    query: normalizedQuery,
                    aliases: aliasesProvider(exercise.id)
                ) else {
                    return nil
                }
                return (exercise, matchScore)
            }
            .sorted { lhs, rhs in
                if lhs.score != rhs.score {
                    return lhs.score > rhs.score
                }
                return lhs.exercise.name.localizedCaseInsensitiveCompare(rhs.exercise.name) == .orderedAscending
            }
            .map(\.exercise)
    }

    // MARK: - Helpers

    private static func bestMatchScore(
        qToken: String,
        in fieldTokens: [String],
        exact: Int,
        prefix: Int,
        substring: Int,
        fuzzyBase: Int
    ) -> Int {
        guard !fieldTokens.isEmpty else { return 0 }

        let maxAllowedDistance: Int
        if qToken.count >= 6 {
            maxAllowedDistance = 2
        } else if qToken.count >= 4 {
            maxAllowedDistance = 1
        } else {
            maxAllowedDistance = 0
        }

        var best = 0
        for fToken in fieldTokens {
            if fToken == qToken {
                return exact
            }
            if fToken.hasPrefix(qToken) {
                best = max(best, prefix)
                continue
            }
            if qToken.count >= 3 && fToken.contains(qToken) {
                best = max(best, substring)
                continue
            }
            if maxAllowedDistance > 0 && abs(fToken.count - qToken.count) <= maxAllowedDistance {
                let distance = levenshtein(qToken, fToken)
                if distance <= maxAllowedDistance {
                    best = max(best, max(1, fuzzyBase - distance * 3))
                }
            }
        }
        return best
    }

    private static func muscleKeywords(for muscle: MuscleGroup) -> [String] {
        switch muscle {
        case .chest:
            return ["chest", "pec", "pecs", "pectoraux", "pectoral", "poitrine"]
        case .back:
            return ["back", "dos", "dorsal", "dorsaux", "lat", "lats", "traps", "trapezes", "rhomboids"]
        case .shoulders:
            return ["shoulder", "shoulders", "epaule", "epaules", "delt", "delts", "deltoid", "deltoide", "deltoides"]
        case .arms:
            return ["arm", "arms", "bras", "bicep", "biceps", "tricep", "triceps", "forearm", "forearms", "avant", "avantbras"]
        case .legs:
            return ["leg", "legs", "jambe", "jambes", "quad", "quads", "quadriceps", "hamstring", "hamstrings", "ischio", "ischios", "glute", "glutes", "fessier", "fessiers", "calf", "calves", "mollet", "mollets", "adductor", "abductor"]
        case .abs:
            return ["abs", "abdo", "abdos", "abdominaux", "core", "oblique", "obliques", "gainage", "trunk"]
        }
    }

    private static func equipmentKeywords(for equipment: Equipment) -> [String] {
        switch equipment {
        case .barbell:
            return ["barbell", "barre", "bb", "ez", "olympic"]
        case .dumbbell:
            return ["dumbbell", "dumbbells", "haltere", "halteres", "db"]
        case .cable:
            return ["cable", "cables", "poulie", "poulies", "rope", "corde", "cuff", "cuffed", "manchette"]
        case .machine:
            return ["machine", "smith", "guided", "guide", "selectorized", "plate", "convergent"]
        case .bodyweight:
            return ["bodyweight", "bw", "poids", "corps", "calisthenics", "weighted", "leste", "lestee"]
        }
    }
}
