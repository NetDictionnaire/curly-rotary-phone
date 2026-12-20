import Foundation

struct FoodProduct: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let brand: String
    let caloriesPer100g: Double
    let proteinPer100g: Double
    let carbsPer100g: Double
    let fatPer100g: Double
    let sodiumMgPer100g: Double
    let potassiumMgPer100g: Double
    let isLocalUSDA: Bool

    var sourceLabel: String {
        isLocalUSDA ? "USDA" : "Open Food Facts"
    }
}

enum FoodAPIError: LocalizedError {
    case invalidURL
    case notFound
    case networkError(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "URL Open Food Facts invalide."
        case .notFound:
            return "Produit introuvable sur Open Food Facts."
        case .networkError(let detail):
            return "Erreur réseau Open Food Facts : \(detail)"
        }
    }
}

enum OpenFoodFactsService {
    private static let userAgent = "IronTrack/2.0 (iOS)"

    // MARK: - Public API

    static func fetchProduct(barcode: String) async throws -> FoodProduct {
        let cleaned = barcode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty,
              let encoded = cleaned.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let url = URL(string: "https://world.openfoodfacts.org/api/v2/product/\(encoded).json") else {
            throw FoodAPIError.invalidURL
        }

        let (data, statusCode) = try await performGET(url: url)

        if statusCode == 404 {
            throw FoodAPIError.notFound
        }
        guard (200...299).contains(statusCode) else {
            throw FoodAPIError.networkError("HTTP \(statusCode)")
        }

        let object: [String: Any]
        do {
            guard let parsed = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                throw FoodAPIError.networkError("Réponse JSON inattendue.")
            }
            object = parsed
        } catch let error as FoodAPIError {
            throw error
        } catch {
            throw FoodAPIError.networkError(error.localizedDescription)
        }

        let status = parseInt(object["status"]) ?? 0
        guard status == 1,
              let productDict = object["product"] as? [String: Any] else {
            throw FoodAPIError.notFound
        }

        guard let product = parseProduct(productDict, fallbackID: cleaned, allowEmptyName: true) else {
            throw FoodAPIError.notFound
        }
        return product
    }

    static func searchProducts(query: String) async throws -> [FoodProduct] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        guard var components = URLComponents(string: "https://world.openfoodfacts.org/cgi/search.pl") else {
            throw FoodAPIError.invalidURL
        }
        components.queryItems = [
            URLQueryItem(name: "search_terms", value: trimmed),
            URLQueryItem(name: "search_simple", value: "1"),
            URLQueryItem(name: "action", value: "process"),
            URLQueryItem(name: "json", value: "1"),
            URLQueryItem(name: "page_size", value: "20"),
            URLQueryItem(name: "fields", value: "code,product_name,product_name_fr,brands,nutriments")
        ]

        guard let url = components.url else {
            throw FoodAPIError.invalidURL
        }

        let (data, statusCode) = try await performGET(url: url)
        guard (200...299).contains(statusCode) else {
            throw FoodAPIError.networkError("HTTP \(statusCode)")
        }

        let object: [String: Any]
        do {
            guard let parsed = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                throw FoodAPIError.networkError("Réponse JSON inattendue.")
            }
            object = parsed
        } catch let error as FoodAPIError {
            throw error
        } catch {
            throw FoodAPIError.networkError(error.localizedDescription)
        }

        guard let rawProducts = object["products"] as? [[String: Any]] else {
            return []
        }

        var seenIDs = Set<String>()
        var results: [FoodProduct] = []
        results.reserveCapacity(rawProducts.count)

        for (index, item) in rawProducts.enumerated() {
            guard let product = parseProduct(item, fallbackID: "off-\(index)", allowEmptyName: false) else {
                continue
            }
            guard !seenIDs.contains(product.id) else { continue }
            seenIDs.insert(product.id)
            results.append(product)
        }

        return results
    }

    // MARK: - Networking

    private static func performGET(url: URL) async throws -> (Data, Int) {
        var request = URLRequest(url: url, timeoutInterval: 20)
        request.httpMethod = "GET"
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else {
                throw FoodAPIError.networkError("Réponse HTTP invalide.")
            }
            return (data, httpResponse.statusCode)
        } catch let error as FoodAPIError {
            throw error
        } catch {
            throw FoodAPIError.networkError(error.localizedDescription)
        }
    }

    // MARK: - Parsing

    private static func parseProduct(
        _ dict: [String: Any],
        fallbackID: String,
        allowEmptyName: Bool
    ) -> FoodProduct? {
        let primaryName = parseString(dict["product_name"])
        let frenchName = parseString(dict["product_name_fr"])
        let resolvedName: String
        if !primaryName.isEmpty {
            resolvedName = primaryName
        } else if !frenchName.isEmpty {
            resolvedName = frenchName
        } else if allowEmptyName {
            resolvedName = "Produit \(fallbackID)"
        } else {
            return nil
        }

        let code = parseString(dict["code"])
        let id = !code.isEmpty ? code : fallbackID
        let brand = parseString(dict["brands"])
        let nutriments = dict["nutriments"] as? [String: Any] ?? [:]

        // Calories: energy-kcal_100g, fallback energy-kj_100g / 4.184
        let kcal: Double
        if let directKcal = parseDouble(nutriments["energy-kcal_100g"]) {
            kcal = directKcal
        } else if let kj = parseDouble(nutriments["energy-kj_100g"]) {
            kcal = kj / 4.184
        } else {
            kcal = 0
        }

        let protein = parseDouble(nutriments["proteins_100g"]) ?? 0
        let carbs = parseDouble(nutriments["carbohydrates_100g"]) ?? 0
        let fat = parseDouble(nutriments["fat_100g"]) ?? 0

        // Sodium (mg): sodium_100g * 1000, fallback salt_100g * 400
        let sodiumMg: Double
        if let sodiumG = parseDouble(nutriments["sodium_100g"]) {
            sodiumMg = sodiumG * 1000.0
        } else if let saltG = parseDouble(nutriments["salt_100g"]) {
            sodiumMg = saltG * 400.0
        } else {
            sodiumMg = 0
        }

        // Potassium (mg): potassium_100g * 1000
        let potassiumMg = (parseDouble(nutriments["potassium_100g"]) ?? 0) * 1000.0

        return FoodProduct(
            id: id,
            name: resolvedName,
            brand: brand,
            caloriesPer100g: max(0, kcal),
            proteinPer100g: max(0, protein),
            carbsPer100g: max(0, carbs),
            fatPer100g: max(0, fat),
            sodiumMgPer100g: max(0, sodiumMg),
            potassiumMgPer100g: max(0, potassiumMg),
            isLocalUSDA: false
        )
    }

    private static func parseString(_ value: Any?) -> String {
        if let str = value as? String {
            return str.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let num = value as? NSNumber {
            return num.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return ""
    }

    private static func parseInt(_ value: Any?) -> Int? {
        if let intValue = value as? Int {
            return intValue
        }
        if let doubleValue = value as? Double {
            return Int(doubleValue)
        }
        if let str = value as? String {
            return Int(str.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        return nil
    }

    private static func parseDouble(_ value: Any?) -> Double? {
        if let doubleValue = value as? Double {
            return doubleValue.isFinite ? doubleValue : nil
        }
        if let intValue = value as? Int {
            return Double(intValue)
        }
        if let num = value as? NSNumber {
            let d = num.doubleValue
            return d.isFinite ? d : nil
        }
        if let str = value as? String {
            let normalized = str
                .replacingOccurrences(of: ",", with: ".")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            guard !normalized.isEmpty, let d = Double(normalized), d.isFinite else {
                return nil
            }
            return d
        }
        return nil
    }
}
