import Foundation
import UIKit

struct AnalyzedMeal: Codable, Sendable {
    var mealName: String
    var items: [String]
    var calories: Double
    var proteinG: Double
    var carbsG: Double
    var fatG: Double
    var sodiumMg: Double
    var potassiumMg: Double
    var confidenceNote: String

    init(
        mealName: String,
        items: [String],
        calories: Double,
        proteinG: Double,
        carbsG: Double,
        fatG: Double,
        sodiumMg: Double,
        potassiumMg: Double,
        confidenceNote: String
    ) {
        self.mealName = mealName
        self.items = items
        self.calories = calories
        self.proteinG = proteinG
        self.carbsG = carbsG
        self.fatG = fatG
        self.sodiumMg = sodiumMg
        self.potassiumMg = potassiumMg
        self.confidenceNote = confidenceNote
    }

    enum CodingKeys: String, CodingKey {
        case mealName
        case items
        case calories
        case proteinG
        case carbsG
        case fatG
        case sodiumMg
        case potassiumMg
        case confidenceNote
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.mealName = try container.decodeIfPresent(String.self, forKey: .mealName)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "Repas analysé"
        self.items = try container.decodeIfPresent([String].self, forKey: .items) ?? []
        self.calories = max(0, Self.decodeFlexibleDouble(from: container, key: .calories) ?? 0)
        self.proteinG = max(0, Self.decodeFlexibleDouble(from: container, key: .proteinG) ?? 0)
        self.carbsG = max(0, Self.decodeFlexibleDouble(from: container, key: .carbsG) ?? 0)
        self.fatG = max(0, Self.decodeFlexibleDouble(from: container, key: .fatG) ?? 0)
        self.sodiumMg = max(0, Self.decodeFlexibleDouble(from: container, key: .sodiumMg) ?? 0)
        self.potassiumMg = max(0, Self.decodeFlexibleDouble(from: container, key: .potassiumMg) ?? 0)
        self.confidenceNote = try container.decodeIfPresent(String.self, forKey: .confidenceNote)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    private static func decodeFlexibleDouble(
        from container: KeyedDecodingContainer<CodingKeys>,
        key: CodingKeys
    ) -> Double? {
        if let value = try? container.decode(Double.self, forKey: key) {
            return value
        }
        if let value = try? container.decode(Int.self, forKey: key) {
            return Double(value)
        }
        if let raw = try? container.decode(String.self, forKey: key) {
            let normalized = raw
                .replacingOccurrences(of: ",", with: ".")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return Double(normalized)
        }
        return nil
    }
}

enum GeminiError: LocalizedError {
    case missingAPIKey
    case invalidImage
    case httpError(Int, String)
    case emptyResponse
    case invalidJSON(String)

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "Clé API Gemini manquante. Ajoute-la dans Profil → Coach IA Gemini."
        case .invalidImage:
            return "Impossible de traiter la photo sélectionnée."
        case .httpError(let statusCode, let message):
            if message.isEmpty {
                return "Erreur API Gemini (HTTP \(statusCode))."
            }
            return "Erreur API Gemini (HTTP \(statusCode)) : \(message)"
        case .emptyResponse:
            return "Réponse vide renvoyée par Gemini."
        case .invalidJSON(let detail):
            return "Format JSON invalide renvoyé par Gemini : \(detail)"
        }
    }
}

enum GeminiService {
    static let availableModels: [String] = [
        "gemini-2.5-flash",
        "gemini-2.5-pro",
        "gemini-2.0-flash"
    ]

    private static let defaultModel = "gemini-2.5-flash"
    private static let baseURL = "https://generativelanguage.googleapis.com/v1beta/models"

    // MARK: - Public API

    static func testAPIKey(_ apiKey: String, model: String) async throws -> Bool {
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else {
            throw GeminiError.missingAPIKey
        }

        let targetModel = resolvedModel(override: model)
        let body: [String: Any] = [
            "contents": [
                [
                    "role": "user",
                    "parts": [
                        ["text": "Réponds uniquement OK."]
                    ]
                ]
            ],
            "generationConfig": [
                "temperature": 0.0,
                "maxOutputTokens": 256
            ]
        ]

        let text = try await performGenerateContent(
            apiKey: trimmedKey,
            model: targetModel,
            payload: body,
            timeout: 30
        )
        return !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    static func analyzeMealPhoto(image: UIImage, userHint: String = "") async throws -> AnalyzedMeal {
        let apiKey = try requireAPIKey()
        let model = resolvedModel(override: nil)

        guard let jpegData = prepareJPEGData(from: image, maxDimension: 1024, quality: 0.65) else {
            throw GeminiError.invalidImage
        }
        let base64Image = jpegData.base64EncodedString()

        let trimmedHint = userHint.trimmingCharacters(in: .whitespacesAndNewlines)
        let hintSection = trimmedHint.isEmpty
            ? "Aucun indice supplémentaire fourni par l'utilisateur."
            : "Indice fourni par l'utilisateur : \"\(trimmedHint)\". Prends-le sérieusement en compte pour affiner les grammages et ingrédients."

        let prompt = """
        Tu es un nutritionniste sportif expert en musculation et recomposition corporelle.
        Analyse cette photo de repas avec rigueur et estime les valeurs nutritionnelles totales de l'assiette / du repas visible.
        \(hintSection)

        Règles impératives :
        1. Ne sous-estime ni les huiles/sauces/assaisonnements cachés ni le sel/sodium.
        2. Sois réaliste sur les portions visibles (taille de l'assiette, épaisseur, densité).
        3. Réponds UNIQUEMENT en JSON valide respectant exactement ce schéma, sans texte autour et sans balises Markdown :
        {
          "mealName": "Nom court et clair du repas en français",
          "items": ["200g blanc de poulet grillé", "180g riz basmati cuit", "..."],
          "calories": 650,
          "proteinG": 52,
          "carbsG": 68,
          "fatG": 14,
          "sodiumMg": 620,
          "potassiumMg": 780,
          "confidenceNote": "Courte note en français sur le niveau de certitude et les incertitudes (sauce, cuisson, poids exact)."
        }
        4. Les valeurs numériques doivent être des nombres (pas de chaînes, pas d'unités).
        5. Si le plat est difficile à évaluer ou flou, donne une estimation prudente et précise-le franchement dans confidenceNote.
        """

        let body: [String: Any] = [
            "contents": [
                [
                    "role": "user",
                    "parts": [
                        ["text": prompt],
                        [
                            "inline_data": [
                                "mime_type": "image/jpeg",
                                "data": base64Image
                            ]
                        ]
                    ]
                ]
            ],
            "generationConfig": [
                "responseMimeType": "application/json",
                "temperature": 0.2
            ]
        ]

        let rawText = try await performGenerateContent(
            apiKey: apiKey,
            model: model,
            payload: body,
            timeout: 45
        )
        let cleanedJSON = stripMarkdownFences(from: rawText)

        guard let data = cleanedJSON.data(using: .utf8) else {
            throw GeminiError.invalidJSON("Encodage UTF-8 impossible.")
        }

        do {
            let decoded = try JSONDecoder().decode(AnalyzedMeal.self, from: data)
            if decoded.mealName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                throw GeminiError.invalidJSON("Le champ mealName est vide.")
            }
            return decoded
        } catch let geminiError as GeminiError {
            throw geminiError
        } catch {
            let snippet = String(cleanedJSON.prefix(300))
            throw GeminiError.invalidJSON(snippet.isEmpty ? error.localizedDescription : snippet)
        }
    }

    static func generateWeeklyCoachReport(
        sessionsThisWeek: [WorkoutSession],
        sessionsPrevWeek: [WorkoutSession],
        mealsThisWeek: [MealEntry],
        bodyweightLogs: [BodyweightLog],
        profile: UserProfileStore
    ) async throws -> (markdown: String, snapshotSummary: String) {
        let apiKey = try requireAPIKey()
        let model = resolvedModel(override: nil)

        let built = buildWeeklyCoachPayload(
            sessionsThisWeek: sessionsThisWeek,
            sessionsPrevWeek: sessionsPrevWeek,
            mealsThisWeek: mealsThisWeek,
            bodyweightLogs: bodyweightLogs,
            profile: profile
        )

        let systemInstruction = """
        Tu es un coach de musculation et nutrition sportive d'élite, exigeant, 100% honnête, cash et direct.
        Règles absolues de ton :
        - Zéro flatterie, zéro compliment gratuit, zéro langue de bois, zéro phrase motivationnelle creuse.
        - Si le travail est bon, dis-le sobrement avec les chiffres. S'il est insuffisant, incohérent ou mal exécuté, dis-le frontalement sans édulcorer.
        - Ne répète pas bêtement les données : analyse-les, confronte-les à l'objectif réel de l'athlète et pointe les écarts concrets.
        - Écris en français clair, structuré en Markdown lisible sur mobile (titres courts, listes concises, chiffres en gras).

        Structure obligatoire du rapport :
        ## 1. Verdict cash de la semaine
        En 3-4 lignes maximum : niveau global d'exécution entraînement + nutrition + PDC.

        ## 2. Ce qui est bon vs ce qui est mauvais
        - **Bon** : uniquement les faits prouvés par les chiffres.
        - **Mauvais** : lacunes, régressions, jours manquants, nutrition hors cible, déséquilibres.

        ## 3. Audit exercices & surcharge progressive
        Cite précisément les exercices où il a progressé, ceux où il a stagné ou régressé vs la semaine précédente (poids, reps, 1RM estimé Epley, volume), et ceux où il aurait dû pousser davantage.

        ## 4. Cohérence du volume, du split et de la fréquence
        Analyse la répartition du volume (séries effectives et tonnage) par groupe musculaire, la fréquence, la durée et l'équilibre global. Signale tout muscle sous-travaillé ou sur-travaillé / redondant.

        ## 5. Verdict franc sur l'alimentation & le poids de corps
        Dis clairement si le total calorique, les protéines (g/kg), glucides, lipides, le sodium et le potassium sont suffisants et cohérents pour progresser et atteindre l'objectif (\(profile.nutritionGoal.rawValue)). Confronte avec la tendance réelle du PDC et les éventuels jours non renseignés.

        ## 6. 3 actions concrètes et chiffrées pour la semaine prochaine
        Exactement 3 actions numérotées, précises, mesurables et immédiatement applicables (charges/reps cibles, volume/séance ou grammages/kcal exacts).
        """

        let body: [String: Any] = [
            "system_instruction": [
                "parts": [
                    ["text": systemInstruction]
                ]
            ],
            "contents": [
                [
                    "role": "user",
                    "parts": [
                        ["text": built.promptText]
                    ]
                ]
            ],
            "generationConfig": [
                "temperature": 0.35
            ]
        ]

        let markdown = try await performGenerateContent(
            apiKey: apiKey,
            model: model,
            payload: body,
            timeout: 90
        ).trimmingCharacters(in: .whitespacesAndNewlines)

        guard !markdown.isEmpty else {
            throw GeminiError.emptyResponse
        }

        return (markdown: markdown, snapshotSummary: built.snapshotSummary)
    }

    // MARK: - Networking

    private static func requireAPIKey() throws -> String {
        guard let key = KeychainHelper.getGeminiAPIKey()?.trimmingCharacters(in: .whitespacesAndNewlines),
              !key.isEmpty else {
            throw GeminiError.missingAPIKey
        }
        return key
    }

    private static func resolvedModel(override: String?) -> String {
        let raw = (override ?? UserProfileStore.shared.geminiModel).trimmingCharacters(in: .whitespacesAndNewlines)
        return raw.isEmpty ? defaultModel : raw
    }

    private static func performGenerateContent(
        apiKey: String,
        model: String,
        payload: [String: Any],
        timeout: TimeInterval
    ) async throws -> String {
        let encodedModel = model.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? defaultModel
        guard var components = URLComponents(string: "\(baseURL)/\(encodedModel):generateContent") else {
            throw GeminiError.httpError(0, "URL Gemini invalide.")
        }
        components.queryItems = [URLQueryItem(name: "key", value: apiKey)]

        guard let url = components.url else {
            throw GeminiError.httpError(0, "URL Gemini invalide.")
        }

        var request = URLRequest(url: url, timeoutInterval: timeout)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw GeminiError.httpError(0, "Réponse HTTP invalide.")
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            let apiMessage = extractAPIErrorMessage(from: data)
            throw GeminiError.httpError(httpResponse.statusCode, apiMessage)
        }

        let text = extractGeneratedText(from: data)
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw GeminiError.emptyResponse
        }
        return text
    }

    private static func extractAPIErrorMessage(from data: Data) -> String {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        }
        if let errorObj = object["error"] as? [String: Any],
           let message = errorObj["message"] as? String {
            return message.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return ""
    }

    private static func extractGeneratedText(from data: Data) -> String {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let candidates = json["candidates"] as? [[String: Any]] else {
            return ""
        }

        for candidate in candidates {
            guard let content = candidate["content"] as? [String: Any],
                  let parts = content["parts"] as? [[String: Any]] else {
                continue
            }

            let nonThoughtTexts = parts.compactMap { part -> String? in
                if let isThought = part["thought"] as? Bool, isThought {
                    return nil
                }
                return part["text"] as? String
            }

            let combined = nonThoughtTexts.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
            if !combined.isEmpty {
                return combined
            }
        }
        return ""
    }

    // MARK: - Image & JSON Helpers

    private static func prepareJPEGData(
        from image: UIImage,
        maxDimension: CGFloat,
        quality: CGFloat
    ) -> Data? {
        let resized = resizeImage(image, maxDimension: maxDimension)
        return resized.jpegData(compressionQuality: quality)
    }

    private static func resizeImage(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        guard size.width > 0, size.height > 0 else { return image }

        let largest = max(size.width, size.height)
        guard largest > maxDimension else { return image }

        let scaleFactor = maxDimension / largest
        let newSize = CGSize(
            width: (size.width * scaleFactor).rounded(),
            height: (size.height * scaleFactor).rounded()
        )

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: newSize, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }

    private static func stripMarkdownFences(from text: String) -> String {
        var trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)

        if trimmed.hasPrefix("```") {
            if let firstNewline = trimmed.firstIndex(of: "\n") {
                trimmed = String(trimmed[trimmed.index(after: firstNewline)...])
            } else {
                trimmed = String(trimmed.dropFirst(3))
            }
        }
        if trimmed.hasSuffix("```") {
            trimmed = String(trimmed.dropLast(3))
        }

        trimmed = trimmed.trimmingCharacters(in: .whitespacesAndNewlines)

        // If Gemini still included prose before/after the JSON object, extract the outer braces.
        if !trimmed.hasPrefix("{"),
           let start = trimmed.firstIndex(of: "{"),
           let end = trimmed.lastIndex(of: "}"),
           start <= end {
            return String(trimmed[start...end])
        }

        return trimmed
    }

    // MARK: - Weekly Coach Payload Builder

    private struct ExerciseWeekStat {
        let exerciseId: String
        let exerciseName: String
        let bestWeight: Double
        let bestReps: Int
        let best1RM: Double
        let totalVolume: Double
        let workingSets: Int
    }

    private struct MuscleVolumeStat {
        var volume: Double = 0
        var sets: Int = 0
    }

    private static func buildWeeklyCoachPayload(
        sessionsThisWeek: [WorkoutSession],
        sessionsPrevWeek: [WorkoutSession],
        mealsThisWeek: [MealEntry],
        bodyweightLogs: [BodyweightLog],
        profile: UserProfileStore
    ) -> (promptText: String, snapshotSummary: String) {
        let calendar = Calendar.current
        let dateFormatter = DateFormatter()
        dateFormatter.locale = Locale(identifier: "fr_FR")
        dateFormatter.dateFormat = "EEE dd/MM"

        let currentSessions = sessionsThisWeek
            .filter(\.isCompleted)
            .sorted { ($0.endedAt ?? $0.startedAt) < ($1.endedAt ?? $1.startedAt) }
        let prevSessions = sessionsPrevWeek
            .filter(\.isCompleted)
            .sorted { ($0.endedAt ?? $0.startedAt) < ($1.endedAt ?? $1.startedAt) }

        let prevExerciseStats = aggregateExerciseStats(in: prevSessions)
        let currentExerciseStats = aggregateExerciseStats(in: currentSessions)
        let currentMuscleVolume = aggregateMuscleVolume(in: currentSessions)
        let prevMuscleVolume = aggregateMuscleVolume(in: prevSessions)

        let totalVolumeCurrent = currentSessions.reduce(0.0) { $0 + $1.totalVolume }
        let totalVolumePrev = prevSessions.reduce(0.0) { $0 + $1.totalVolume }
        let totalSetsCurrent = currentMuscleVolume.values.reduce(0) { $0 + $1.sets }
        let totalSetsPrev = prevMuscleVolume.values.reduce(0) { $0 + $1.sets }
        let totalDurationCurrent = currentSessions.reduce(0.0) { $0 + $1.durationSeconds }
        let totalDurationPrev = prevSessions.reduce(0.0) { $0 + $1.durationSeconds }

        var lines: [String] = []
        lines.append("=== PROFIL & OBJECTIF ===")
        lines.append("Sexe : \(profile.sex.rawValue) | Âge : \(profile.age) ans | Taille : \(Int(profile.heightCm.rounded())) cm | PDC profil : \(format1(profile.bodyweightKg)) kg | IMC : \(format1(profile.bmi))")
        lines.append("Objectif nutritionnel : \(profile.nutritionGoal.rawValue) (\(profile.nutritionGoal.descriptionFR))")
        lines.append("Cibles quotidiennes : \(Int(profile.targetCalories.rounded())) kcal | Protéines : \(Int(profile.targetProteinG.rounded()))g (\(format2(profile.targetProteinG / max(profile.bodyweightKg, 1))) g/kg) | Glucides : \(Int(profile.targetCarbsG.rounded()))g | Lipides : \(Int(profile.targetFatG.rounded()))g | Sodium : \(Int(profile.targetSodiumMg.rounded())) mg | Potassium : \(Int(profile.targetPotassiumMg.rounded())) mg")
        lines.append("")

        lines.append("=== SYNTHÈSE ENTRAÎNEMENT (7 derniers jours vs 7 jours précédents) ===")
        let uniqueNames = Array(Set(currentSessions.map(\.name))).sorted()
        lines.append("Séances : \(currentSessions.count) vs \(prevSessions.count) (delta : \(signedInt(currentSessions.count - prevSessions.count)))")
        lines.append("Split / noms des séances cette semaine : \(uniqueNames.isEmpty ? "aucune séance" : uniqueNames.joined(separator: ", "))")
        lines.append("Tonnage total (hors échauffement) : \(Int(totalVolumeCurrent.rounded())) kg vs \(Int(totalVolumePrev.rounded())) kg (\(formatDeltaPct(current: totalVolumeCurrent, previous: totalVolumePrev)))")
        lines.append("Séries effectives (hors échauffement) : \(totalSetsCurrent) vs \(totalSetsPrev) (delta : \(signedInt(totalSetsCurrent - totalSetsPrev)))")
        let avgDurationCurrent = currentSessions.isEmpty ? 0 : totalDurationCurrent / Double(currentSessions.count)
        let avgDurationPrev = prevSessions.isEmpty ? 0 : totalDurationPrev / Double(prevSessions.count)
        lines.append("Durée totale : \(StatsCalculator.formatDuration(totalDurationCurrent)) (moyenne \(StatsCalculator.formatDuration(avgDurationCurrent))/séance) vs \(StatsCalculator.formatDuration(totalDurationPrev)) (moyenne \(StatsCalculator.formatDuration(avgDurationPrev))/séance)")
        lines.append("")

        lines.append("=== DÉTAIL DES SÉANCES DE LA SEMAINE ACTUELLE ===")
        if currentSessions.isEmpty {
            lines.append("AUCUNE séance complétée sur les 7 derniers jours.")
        } else {
            for session in currentSessions {
                let d = session.endedAt ?? session.startedAt
                lines.append("• \(session.name) — \(dateFormatter.string(from: d)) | Durée : \(StatsCalculator.formatDuration(session.durationSeconds)) | Volume : \(Int(session.totalVolume.rounded())) kg")
                for ex in session.sortedExercises {
                    let completedSets = ex.sortedSets.filter(\.isCompleted)
                    if completedSets.isEmpty {
                        lines.append("  - \(ex.exerciseName) [\(ex.primaryMuscle.rawValue)] : aucune série validée")
                        continue
                    }
                    let setsText = completedSets.map { s -> String in
                        let w = StatsCalculator.formatWeight(s.weight)
                        let typeSuffix = s.setType == .working ? "" : "[\(s.setType.shortCode)]"
                        let prSuffix = s.isPR ? "★PR" : ""
                        return "\(w)×\(s.reps)\(typeSuffix)\(prSuffix)"
                    }.joined(separator: ", ")

                    let working = completedSets.filter { $0.setType != .warmup }
                    let relevant = working.isEmpty ? completedSets : working
                    let sessionBest = relevant.max {
                        StatsCalculator.estimated1RM(weight: $0.weight, reps: $0.reps, formula: .epley) <
                        StatsCalculator.estimated1RM(weight: $1.weight, reps: $1.reps, formula: .epley)
                    }
                    let sessionBest1RM = sessionBest.map {
                        StatsCalculator.estimated1RM(weight: $0.weight, reps: $0.reps, formula: .epley)
                    } ?? 0
                    let sessionVolume = relevant.reduce(0.0) { $0 + $1.volume }

                    var deltaText = "nouveau / pas de réf. S-1"
                    if let prev = prevExerciseStats[ex.exerciseId] {
                        let d1RM = sessionBest1RM - prev.best1RM
                        let dVol = sessionVolume - prev.totalVolume
                        deltaText = "vs S-1 (\(StatsCalculator.formatWeight(prev.bestWeight))×\(prev.bestReps), 1RM \(format1(prev.best1RM)) kg, vol \(Int(prev.totalVolume.rounded())) kg) → 1RM \(signed1(d1RM)) kg, vol \(signedInt(Int(dVol.rounded()))) kg"
                    }
                    lines.append("  - \(ex.exerciseName) [\(ex.primaryMuscle.rawValue)] : \(setsText) | \(deltaText)")
                }
            }
        }
        lines.append("")

        let missingExercises = prevExerciseStats.values
            .filter { currentExerciseStats[$0.exerciseId] == nil }
            .sorted { $0.exerciseName < $1.exerciseName }
        if !missingExercises.isEmpty {
            lines.append("=== EXERCICES PRÉSENTS S-1 MAIS ABSENTS CETTE SEMAINE ===")
            for ex in missingExercises {
                lines.append("• \(ex.exerciseName) : S-1 meilleur \(StatsCalculator.formatWeight(ex.bestWeight))×\(ex.bestReps) (1RM \(format1(ex.best1RM)) kg, vol \(Int(ex.totalVolume.rounded())) kg, \(ex.workingSets) séries)")
            }
            lines.append("")
        }

        if !prevSessions.isEmpty {
            lines.append("=== RÉSUMÉ DES SÉANCES S-1 ===")
            for session in prevSessions {
                let d = session.endedAt ?? session.startedAt
                lines.append("• \(session.name) — \(dateFormatter.string(from: d)) | Durée : \(StatsCalculator.formatDuration(session.durationSeconds)) | Volume : \(Int(session.totalVolume.rounded())) kg | Exercices : \(session.sortedExercises.map(\.exerciseName).joined(separator: ", "))")
            }
            lines.append("")
        }

        lines.append("=== VOLUME HEBDOMADAIRE PAR GROUPE MUSCULAIRE (séries effectives / tonnage) ===")
        for muscle in MuscleGroup.allCases {
            let cur = currentMuscleVolume[muscle] ?? MuscleVolumeStat()
            let prv = prevMuscleVolume[muscle] ?? MuscleVolumeStat()
            lines.append("• \(muscle.rawValue) : \(cur.sets) séries / \(Int(cur.volume.rounded())) kg  (S-1 : \(prv.sets) séries / \(Int(prv.volume.rounded())) kg | delta séries : \(signedInt(cur.sets - prv.sets)))")
        }
        lines.append("")

        lines.append("=== NUTRITION SUR LES 7 DERNIERS JOURS ===")
        let groupedMeals = Dictionary(grouping: mealsThisWeek) { calendar.startOfDay(for: $0.date) }
        let loggedDaysCount = groupedMeals.count
        var avgKcal = 0.0
        var avgProtein = 0.0
        var avgCarbs = 0.0
        var avgFat = 0.0
        var avgSodium = 0.0
        var avgPotassium = 0.0

        if loggedDaysCount == 0 {
            lines.append("AUCUN repas enregistré sur les 7 derniers jours.")
        } else {
            let divisor = Double(loggedDaysCount)
            avgKcal = mealsThisWeek.reduce(0.0) { $0 + $1.calories } / divisor
            avgProtein = mealsThisWeek.reduce(0.0) { $0 + $1.proteinG } / divisor
            avgCarbs = mealsThisWeek.reduce(0.0) { $0 + $1.carbsG } / divisor
            avgFat = mealsThisWeek.reduce(0.0) { $0 + $1.fatG } / divisor
            avgSodium = mealsThisWeek.reduce(0.0) { $0 + $1.sodiumMg } / divisor
            avgPotassium = mealsThisWeek.reduce(0.0) { $0 + $1.potassiumMg } / divisor

            lines.append("Jours logués : \(loggedDaysCount)/7 | Repas totaux : \(mealsThisWeek.count)")
            if loggedDaysCount < 7 {
                lines.append("ATTENTION : \(7 - loggedDaysCount) jour(s) sans aucune saisie nutritionnelle (moyennes calculées sur les \(loggedDaysCount) jour(s) logués).")
            }
            lines.append("Moyennes / jour logué vs Cibles :")
            lines.append("• Calories : \(Int(avgKcal.rounded())) kcal (cible \(Int(profile.targetCalories.rounded())), écart \(signedInt(Int((avgKcal - profile.targetCalories).rounded()))) kcal)")
            lines.append("• Protéines : \(format1(avgProtein)) g (\(format2(avgProtein / max(profile.bodyweightKg, 1))) g/kg PDC | cible \(Int(profile.targetProteinG.rounded())) g, écart \(signed1(avgProtein - profile.targetProteinG)) g)")
            lines.append("• Glucides : \(format1(avgCarbs)) g (cible \(Int(profile.targetCarbsG.rounded())) g, écart \(signed1(avgCarbs - profile.targetCarbsG)) g)")
            lines.append("• Lipides : \(format1(avgFat)) g (cible \(Int(profile.targetFatG.rounded())) g, écart \(signed1(avgFat - profile.targetFatG)) g)")
            lines.append("• Sodium : \(Int(avgSodium.rounded())) mg (cible \(Int(profile.targetSodiumMg.rounded())) mg, écart \(signedInt(Int((avgSodium - profile.targetSodiumMg).rounded()))) mg)")
            lines.append("• Potassium : \(Int(avgPotassium.rounded())) mg (cible \(Int(profile.targetPotassiumMg.rounded())) mg, écart \(signedInt(Int((avgPotassium - profile.targetPotassiumMg).rounded()))) mg)")

            lines.append("Détail par jour :")
            for day in groupedMeals.keys.sorted() {
                let dayMeals = groupedMeals[day] ?? []
                let dKcal = dayMeals.reduce(0.0) { $0 + $1.calories }
                let dP = dayMeals.reduce(0.0) { $0 + $1.proteinG }
                let dC = dayMeals.reduce(0.0) { $0 + $1.carbsG }
                let dF = dayMeals.reduce(0.0) { $0 + $1.fatG }
                let dNa = dayMeals.reduce(0.0) { $0 + $1.sodiumMg }
                let dK = dayMeals.reduce(0.0) { $0 + $1.potassiumMg }
                lines.append("  - \(dateFormatter.string(from: day)) (\(dayMeals.count) repas) : \(Int(dKcal.rounded())) kcal | P \(Int(dP.rounded()))g | G \(Int(dC.rounded()))g | L \(Int(dF.rounded()))g | Na \(Int(dNa.rounded()))mg | K \(Int(dK.rounded()))mg")
            }
        }
        lines.append("")

        lines.append("=== ÉVOLUTION DU POIDS DE CORPS (PDC) ===")
        let sortedLogs = bodyweightLogs.sorted { $0.date < $1.date }
        var bwSnapshot = "PDC \(format1(profile.bodyweightKg)) kg"
        if sortedLogs.isEmpty {
            lines.append("Aucune pesée enregistrée. PDC actuel du profil : \(format1(profile.bodyweightKg)) kg.")
        } else {
            let latest = sortedLogs.last!
            let first = sortedLogs.first!
            let totalDelta = latest.weightKg - first.weightKg
            lines.append("Nombre de pesées : \(sortedLogs.count) | Première : \(format1(first.weightKg)) kg (\(dateFormatter.string(from: first.date))) | Dernière : \(format1(latest.weightKg)) kg (\(dateFormatter.string(from: latest.date))) | Delta global : \(signed1(totalDelta)) kg")

            let sevenDaysAgo = calendar.date(byAdding: .day, value: -7, to: latest.date) ?? latest.date
            let last7Logs = sortedLogs.filter { $0.date >= sevenDaysAgo }
            let prev7Logs = sortedLogs.filter { $0.date < sevenDaysAgo }
            if !last7Logs.isEmpty {
                let avgLast7 = last7Logs.reduce(0.0) { $0 + $1.weightKg } / Double(last7Logs.count)
                if !prev7Logs.isEmpty {
                    let avgPrev7 = prev7Logs.reduce(0.0) { $0 + $1.weightKg } / Double(prev7Logs.count)
                    let diff = avgLast7 - avgPrev7
                    lines.append("Moyenne 7 derniers jours : \(format2(avgLast7)) kg vs période précédente \(format2(avgPrev7)) kg (tendance : \(signed2(diff)) kg)")
                    bwSnapshot = "PDC \(format1(latest.weightKg)) kg (\(signed1(diff)))"
                } else {
                    lines.append("Moyenne sur les pesées récentes : \(format2(avgLast7)) kg")
                    bwSnapshot = "PDC \(format1(latest.weightKg)) kg (\(signed1(totalDelta)))"
                }
            }

            let recentDisplay = Array(sortedLogs.suffix(14))
            let logsLine = recentDisplay.map { "\(dateFormatter.string(from: $0.date)): \(format1($0.weightKg))kg" }.joined(separator: " | ")
            lines.append("Historique récent : \(logsLine)")
        }

        let promptText = lines.joined(separator: "\n")

        var snapshotParts: [String] = []
        snapshotParts.append("\(currentSessions.count) séance\(currentSessions.count > 1 ? "s" : "")")
        snapshotParts.append("\(formatThousands(totalVolumeCurrent)) kg")
        if loggedDaysCount > 0 {
            snapshotParts.append("\(Int(avgKcal.rounded())) kcal/j")
            snapshotParts.append("\(Int(avgProtein.rounded()))g P")
        } else {
            snapshotParts.append("0 repas logué")
        }
        snapshotParts.append(bwSnapshot)

        return (promptText: promptText, snapshotSummary: snapshotParts.joined(separator: " • "))
    }

    private static func aggregateExerciseStats(in sessions: [WorkoutSession]) -> [String: ExerciseWeekStat] {
        var result: [String: ExerciseWeekStat] = [:]

        for session in sessions {
            for ex in session.sortedExercises {
                let validSets = ex.sortedSets.filter { $0.isCompleted && $0.setType != .warmup }
                guard !validSets.isEmpty else { continue }

                var bestW = result[ex.exerciseId]?.bestWeight ?? 0
                var bestR = result[ex.exerciseId]?.bestReps ?? 0
                var best1RM = result[ex.exerciseId]?.best1RM ?? 0
                var vol = result[ex.exerciseId]?.totalVolume ?? 0
                var count = result[ex.exerciseId]?.workingSets ?? 0

                for set in validSets {
                    let est = StatsCalculator.estimated1RM(weight: set.weight, reps: set.reps, formula: .epley)
                    if est > best1RM || (est == best1RM && set.weight > bestW) {
                        best1RM = est
                        bestW = set.weight
                        bestR = set.reps
                    }
                    vol += set.volume
                    count += 1
                }

                result[ex.exerciseId] = ExerciseWeekStat(
                    exerciseId: ex.exerciseId,
                    exerciseName: ex.exerciseName,
                    bestWeight: bestW,
                    bestReps: bestR,
                    best1RM: best1RM,
                    totalVolume: vol,
                    workingSets: count
                )
            }
        }
        return result
    }

    private static func aggregateMuscleVolume(in sessions: [WorkoutSession]) -> [MuscleGroup: MuscleVolumeStat] {
        var map: [MuscleGroup: MuscleVolumeStat] = [:]
        for session in sessions {
            for ex in session.exercises {
                let muscle = ex.primaryMuscle
                for set in ex.sets where set.isCompleted && set.setType != .warmup {
                    var stat = map[muscle] ?? MuscleVolumeStat()
                    stat.volume += set.volume
                    stat.sets += 1
                    map[muscle] = stat
                }
            }
        }
        return map
    }

    // MARK: - Formatting Helpers

    private static func format1(_ value: Double) -> String {
        String(format: "%.1f", value)
    }

    private static func format2(_ value: Double) -> String {
        String(format: "%.2f", value)
    }

    private static func signedInt(_ value: Int) -> String {
        value >= 0 ? "+\(value)" : "\(value)"
    }

    private static func signed1(_ value: Double) -> String {
        value >= 0 ? String(format: "+%.1f", value) : String(format: "%.1f", value)
    }

    private static func signed2(_ value: Double) -> String {
        value >= 0 ? String(format: "+%.2f", value) : String(format: "%.2f", value)
    }

    private static func formatDeltaPct(current: Double, previous: Double) -> String {
        guard previous > 0 else {
            return current > 0 ? "nouveau" : "0%"
        }
        let pct = ((current - previous) / previous) * 100.0
        return pct >= 0 ? String(format: "+%.1f%%", pct) : String(format: "%.1f%%", pct)
    }

    private static func formatThousands(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = " "
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value.rounded())) ?? "\(Int(value.rounded()))"
    }
}
