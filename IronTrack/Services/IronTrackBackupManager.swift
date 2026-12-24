import Foundation
import SQLite3
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

// MARK: - SwiftUI Document Wrapper

struct IronTrackBackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        self.data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

// MARK: - Codable Backup DTOs

struct IronTrackProfileDTO: Codable {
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

struct IronTrackExerciseDTO: Codable {
    var id: String
    var name: String
    var primaryMuscleRaw: String
    var secondaryMusclesRaw: [String]
    var equipmentRaw: String
    var notes: String
    var isCustom: Bool
    var isTrending: Bool
    var createdAt: Date
}

struct IronTrackTemplateExerciseDTO: Codable {
    var id: UUID
    var exerciseId: String
    var exerciseName: String
    var order: Int
    var defaultSets: Int
    var defaultRestSeconds: Int
    var targetReps: String
    var notes: String
}

struct IronTrackTemplateDTO: Codable {
    var id: UUID
    var name: String
    var notes: String
    var colorHex: String
    var createdAt: Date
    var lastUsedAt: Date?
    var exercises: [IronTrackTemplateExerciseDTO]
}

struct IronTrackSetDTO: Codable {
    var id: UUID
    var order: Int
    var weight: Double
    var reps: Int
    var rpe: Double?
    var rir: Int?
    var setTypeRaw: String
    var isCompleted: Bool
    var isPR: Bool
    var completedAt: Date?
}

struct IronTrackSessionExerciseDTO: Codable {
    var id: UUID
    var exerciseId: String
    var exerciseName: String
    var primaryMuscleRaw: String
    var equipmentRaw: String
    var order: Int
    var restSeconds: Int
    var notes: String
    var sets: [IronTrackSetDTO]
}

struct IronTrackSessionDTO: Codable {
    var id: UUID
    var name: String
    var templateId: UUID?
    var startedAt: Date
    var endedAt: Date?
    var isCompleted: Bool
    var notes: String
    var exercises: [IronTrackSessionExerciseDTO]
}

struct IronTrackMealDTO: Codable {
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
    var photoFileName: String?
    var photoData: Data?
    var date: Date
}

struct IronTrackFavoriteMealDTO: Codable {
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
}

struct IronTrackBodyweightDTO: Codable {
    var id: UUID
    var weightKg: Double
    var date: Date
    var note: String
}

struct IronTrackAIReportDTO: Codable {
    var id: UUID
    var weekStart: Date
    var weekEnd: Date
    var createdAt: Date
    var modelUsed: String
    var markdownContent: String
    var statsSnapshotSummary: String
}

struct IronTrackBackupSnapshot: Codable {
    var schemaVersion: Int
    var appName: String
    var exportedAt: Date
    var profile: IronTrackProfileDTO
    var customExercises: [IronTrackExerciseDTO]
    var templates: [IronTrackTemplateDTO]
    var sessions: [IronTrackSessionDTO]
    var meals: [IronTrackMealDTO]
    var favorites: [IronTrackFavoriteMealDTO]
    var bodyweightLogs: [IronTrackBodyweightDTO]
    var aiReports: [IronTrackAIReportDTO]

    var userRecordCount: Int {
        customExercises.count + sessions.count + meals.count + favorites.count + bodyweightLogs.count + aiReports.count
    }

    var hasUserData: Bool {
        userRecordCount > 0
    }
}

struct IronTrackLocalBackupInfo: Identifiable {
    let url: URL
    let name: String
    let date: Date
    let sizeBytes: Int64
    var id: String { url.path }
}

struct IronTrackRestoreSummary {
    var exercises: Int = 0
    var templates: Int = 0
    var sessions: Int = 0
    var meals: Int = 0
    var favorites: Int = 0
    var bodyweightLogs: Int = 0
    var aiReports: Int = 0
    var profileRestored: Bool = false

    var totalItems: Int {
        exercises + templates + sessions + meals + favorites + bodyweightLogs + aiReports
    }

    var messageFR: String {
        if totalItems == 0 && !profileRestored {
            return "Aucune nouvelle donnée à restaurer (tout était déjà présent)."
        }
        var parts: [String] = []
        if sessions > 0 { parts.append("\(sessions) séance\(sessions > 1 ? "s" : "")") }
        if meals > 0 { parts.append("\(meals) repas") }
        if favorites > 0 { parts.append("\(favorites) favori\(favorites > 1 ? "s" : "")") }
        if templates > 0 { parts.append("\(templates) programme\(templates > 1 ? "s" : "")") }
        if exercises > 0 { parts.append("\(exercises) exo\(exercises > 1 ? "s" : "")") }
        if bodyweightLogs > 0 { parts.append("\(bodyweightLogs) pesée\(bodyweightLogs > 1 ? "s" : "")") }
        if aiReports > 0 { parts.append("\(aiReports) bilan\(aiReports > 1 ? "s" : "") IA") }
        if profileRestored && parts.isEmpty {
            return "Profil restauré avec succès."
        }
        return "Restauré : " + parts.joined(separator: ", ") + "."
    }
}

// MARK: - Storage & Backup Manager

enum IronTrackBackupManager {
    private static let fm = FileManager.default
    private static let maxDailySnapshots = 7
    private static let externalBookmarkFileName = "external_backup_bookmark.dat"
    private static let externalFolderNameFileName = "external_backup_folder_name.txt"
    private static let externalMirrorFileName = "IronTrack-auto-backup.json"

    // Boot state (MainActor-only mutated during app launch)
    @MainActor static var storeExistedBeforeLaunch = false
    @MainActor static var storeWasResetAfterFailure = false
    @MainActor static var lastRecoveryMessage: String?
    @MainActor static var lastBackupDate: Date?
    @MainActor static var lastExternalBackupDate: Date?
    @MainActor private static var didFinishBootstrap = false
    @MainActor private static var pendingBackupTask: Task<Void, Never>?

    // MARK: - Directories (isolated in Documents/IronTrackData, visible in Files app)

    static var documentsURL: URL {
        fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    static var dataDir: URL {
        ensureDirectory(documentsURL.appendingPathComponent("IronTrackData", isDirectory: true))
    }

    static var storeURL: URL {
        dataDir.appendingPathComponent("IronTrack.store")
    }

    static var preferencesURL: URL {
        dataDir.appendingPathComponent("preferences.json")
    }

    static var backupsDir: URL {
        ensureDirectory(dataDir.appendingPathComponent("Backups", isDirectory: true))
    }

    static var mealPhotosDir: URL {
        ensureDirectory(dataDir.appendingPathComponent("MealPhotos", isDirectory: true))
    }

    static var latestBackupURL: URL {
        backupsDir.appendingPathComponent("latest_backup.json")
    }

    private static var externalBookmarkURL: URL {
        dataDir.appendingPathComponent(externalBookmarkFileName)
    }

    private static var externalFolderNameURL: URL {
        dataDir.appendingPathComponent(externalFolderNameFileName)
    }

    private static var legacyStoreURL: URL {
        let appSupport = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return appSupport.appendingPathComponent("default.store")
    }

    @discardableResult
    private static func ensureDirectory(_ url: URL) -> URL {
        if !fm.fileExists(atPath: url.path) {
            try? fm.createDirectory(at: url, withIntermediateDirectories: true)
        }
        return url
    }

    // MARK: - ModelContainer Creation (Isolated Store + Safe Fallback)

    @MainActor
    static func makeModelContainer(schema: Schema) -> ModelContainer {
        _ = dataDir
        let targetURL = storeURL
        storeExistedBeforeLaunch = fm.fileExists(atPath: targetURL.path)

        let isolatedConfig = ModelConfiguration(
            schema: schema,
            url: targetURL,
            allowsSave: true,
            cloudKitDatabase: .none
        )

        do {
            return try ModelContainer(for: schema, configurations: [isolatedConfig])
        } catch {
            // Preserve the unreadable store instead of deleting it, then rebuild cleanly so backups can restore.
            quarantineStoreFiles(at: targetURL)
            storeWasResetAfterFailure = true
            storeExistedBeforeLaunch = false
            do {
                return try ModelContainer(for: schema, configurations: [isolatedConfig])
            } catch {
                // Ultimate fallback: never leave the user with a hard launch crash.
                let fallbackConfig = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
                lastRecoveryMessage = "Base locale temporairement inaccessible : restauration mémoire activée. Exporte une sauvegarde JSON dès que possible."
                do {
                    return try ModelContainer(for: schema, configurations: [fallbackConfig])
                } catch {
                    fatalError("Impossible d'initialiser SwiftData pour IronTrack : \(error.localizedDescription)")
                }
            }
        }
    }

    private static func quarantineStoreFiles(at baseURL: URL) {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let stamp = formatter.string(from: Date())
        for suffix in ["", "-wal", "-shm"] {
            let src = URL(fileURLWithPath: baseURL.path + suffix)
            if fm.fileExists(atPath: src.path) {
                let dst = URL(fileURLWithPath: baseURL.path + ".corrupt-\(stamp)" + suffix)
                try? fm.moveItem(at: src, to: dst)
            }
        }
    }

    // MARK: - Bootstrap: Legacy Migration + Auto-Recovery

    @MainActor
    static func bootstrapRecoveryIfNeeded(schema: Schema, context: ModelContext) {
        // 1. If our isolated store is brand new and legacy Application Support/default.store belongs to IronTrack, migrate it safely.
        if !storeExistedBeforeLaunch && !storeWasResetAfterFailure {
            if let legacySummary = migrateLegacyDefaultStoreIfOwned(schema: schema, into: context),
               legacySummary.totalItems > 0 {
                lastRecoveryMessage = "Données migrées vers le stockage protégé IronTrack (\(legacySummary.messageFR))."
            }
        }

        // 2. If store was reset after failure OR database is empty while a non-empty backup exists, auto-restore!
        let dbEmpty = isDatabaseEmptyOfUserData(context: context)
        if storeWasResetAfterFailure || (dbEmpty && latestBackupHasUserData()) {
            if let restored = restoreFromBestAvailableBackup(context: context, replaceTemplatesIfEmpty: dbEmpty),
               restored.totalItems > 0 || restored.profileRestored {
                lastRecoveryMessage = "Sauvegarde automatique restaurée : \(restored.messageFR)"
            }
        } else if dbEmpty, let extSummary = tryRestoreFromExternalFolderIfPresent(context: context),
                  extSummary.totalItems > 0 {
            lastRecoveryMessage = "Sauvegarde externe (iCloud/Fichiers) restaurée : \(extSummary.messageFR)"
        }

        didFinishBootstrap = true
        lastBackupDate = fileModificationDate(latestBackupURL)
    }

    @MainActor
    static func markBootstrapFinishedAndSaveInitialBackup(context: ModelContext) {
        didFinishBootstrap = true
        // Never overwrite an existing non-empty backup with an empty database on launch.
        if isDatabaseEmptyOfUserData(context: context) && latestBackupHasUserData() {
            return
        }
        saveAutoBackup(context: context, forceDailyCheck: true)
    }

    // MARK: - Legacy default.store Detection & Safe Read-Only Migration

    private static func sqliteStoreContainsTable(_ tableName: String, at url: URL) -> Bool {
        guard fm.fileExists(atPath: url.path) else { return false }
        var db: OpaquePointer?
        guard sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else {
            if let db { sqlite3_close(db) }
            return false
        }
        defer { sqlite3_close(db) }

        var stmt: OpaquePointer?
        let sql = "SELECT 1 FROM sqlite_master WHERE type='table' AND name=? LIMIT 1;"
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return false }
        defer { sqlite3_finalize(stmt) }

        return tableName.withCString { cStr in
            guard sqlite3_bind_text(stmt, 1, cStr, -1, nil) == SQLITE_OK else { return false }
            return sqlite3_step(stmt) == SQLITE_ROW
        }
    }

    @MainActor
    private static func migrateLegacyDefaultStoreIfOwned(schema: Schema, into targetContext: ModelContext) -> IronTrackRestoreSummary? {
        let legacyURL = legacyStoreURL
        guard fm.fileExists(atPath: legacyURL.path) else { return nil }
        // Only open legacy default.store if it contains IronTrack tables (prevents touching PulseWave's store in shared containers!).
        guard sqliteStoreContainsTable("ZWORKOUTSESSION", at: legacyURL)
            || sqliteStoreContainsTable("ZMEALENTRY", at: legacyURL) else {
            return nil
        }

        let legacyConfig = ModelConfiguration(
            schema: schema,
            url: legacyURL,
            allowsSave: false,
            cloudKitDatabase: .none
        )

        guard let legacyContainer = try? ModelContainer(for: schema, configurations: [legacyConfig]) else {
            return nil
        }
        let legacySnapshot = makeSnapshot(context: legacyContainer.mainContext, includeInlinePhotos: true, persistPhotoSidecars: true)
        guard legacySnapshot.hasUserData || !legacySnapshot.templates.isEmpty else {
            return nil
        }
        return restore(snapshot: legacySnapshot, into: targetContext, restoreProfile: false)
    }

    // MARK: - Auto-Backup Scheduling

    @MainActor
    static func scheduleAutoBackup(context: ModelContext) {
        guard didFinishBootstrap else { return }
        pendingBackupTask?.cancel()
        pendingBackupTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(700))
            guard !Task.isCancelled else { return }
            saveAutoBackup(context: context, forceDailyCheck: false)
        }
    }

    @MainActor
    static func saveAutoBackup(context: ModelContext, forceDailyCheck: Bool = true) {
        guard didFinishBootstrap else { return }
        pendingBackupTask?.cancel()
        pendingBackupTask = nil

        let snapshot = makeSnapshot(context: context, includeInlinePhotos: false, persistPhotoSidecars: true)
        guard let data = encodeSnapshot(snapshot) else { return }

        do {
            try data.write(to: latestBackupURL, options: .atomic)
            lastBackupDate = Date()
        } catch {
            return
        }

        // Daily rotating snapshot (never overwrite a populated daily snapshot with an empty one).
        if forceDailyCheck || snapshot.hasUserData {
            let dayFormatter = DateFormatter()
            dayFormatter.dateFormat = "yyyy-MM-dd"
            let dayName = "backup-\(dayFormatter.string(from: Date())).json"
            let dayURL = backupsDir.appendingPathComponent(dayName)
            let shouldWriteDaily: Bool
            if !fm.fileExists(atPath: dayURL.path) {
                shouldWriteDaily = snapshot.hasUserData
            } else if let existing = readSnapshot(from: dayURL) {
                shouldWriteDaily = snapshot.userRecordCount >= existing.userRecordCount && snapshot.hasUserData
            } else {
                shouldWriteDaily = snapshot.hasUserData
            }
            if shouldWriteDaily {
                try? data.write(to: dayURL, options: .atomic)
            }
            pruneOldDailySnapshots()
        }

        // Mirror automatically to user-chosen external folder (e.g. iCloud Drive) if configured.
        if fm.fileExists(atPath: externalBookmarkURL.path) {
            if snapshot.hasUserData {
                let mirrorData = forceDailyCheck
                    ? (exportBackupData(context: context) ?? data)
                    : data
                writeToExternalBackupFolderIfConfigured(data: mirrorData)
            }
        }
    }

    @MainActor
    static func exportBackupData(context: ModelContext) -> Data? {
        let snapshot = makeSnapshot(context: context, includeInlinePhotos: true, persistPhotoSidecars: true)
        return encodeSnapshot(snapshot)
    }

    static func defaultExportFilename() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return "IronTrack-Sauvegarde-\(formatter.string(from: Date())).json"
    }

    // MARK: - Snapshot List & Restore

    static func listLocalBackups() -> [IronTrackLocalBackupInfo] {
        guard let urls = try? fm.contentsOfDirectory(
            at: backupsDir,
            includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey],
            options: [.skipsHiddenFiles]
        ) else { return [] }

        return urls
            .filter { $0.pathExtension.lowercased() == "json" }
            .compactMap { url -> IronTrackLocalBackupInfo? in
                let attrs = try? url.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey])
                let date = attrs?.contentModificationDate ?? Date.distantPast
                let size = Int64(attrs?.fileSize ?? 0)
                return IronTrackLocalBackupInfo(url: url, name: url.lastPathComponent, date: date, sizeBytes: size)
            }
            .sorted { $0.date > $1.date }
    }

    @MainActor
    static func restoreFromURL(_ url: URL, context: ModelContext, restoreProfile: Bool = true) throws -> IronTrackRestoreSummary {
        let needsSecurity = url.startAccessingSecurityScopedResource()
        defer {
            if needsSecurity { url.stopAccessingSecurityScopedResource() }
        }
        let data = try Data(contentsOf: url)
        return try restoreFromData(data, context: context, restoreProfile: restoreProfile)
    }

    @MainActor
    static func restoreFromData(_ data: Data, context: ModelContext, restoreProfile: Bool = true) throws -> IronTrackRestoreSummary {
        let snapshot = try decodeSnapshot(data)
        let summary = restore(snapshot: snapshot, into: context, restoreProfile: restoreProfile)
        saveAutoBackup(context: context, forceDailyCheck: true)
        return summary
    }

    @MainActor
    private static func restoreFromBestAvailableBackup(context: ModelContext, replaceTemplatesIfEmpty: Bool) -> IronTrackRestoreSummary? {
        // 1. Prefer latest_backup.json if populated
        if let latest = readSnapshot(from: latestBackupURL), latest.hasUserData || (replaceTemplatesIfEmpty && !latest.templates.isEmpty) {
            return restore(snapshot: latest, into: context, restoreProfile: true)
        }
        // 2. Fallback to the newest non-empty daily backup
        let candidates = listLocalBackups()
            .filter { $0.url != latestBackupURL }
            .compactMap { info -> IronTrackBackupSnapshot? in readSnapshot(from: info.url) }
            .filter { $0.hasUserData }
            .sorted { $0.exportedAt > $1.exportedAt }

        if let best = candidates.first {
            return restore(snapshot: best, into: context, restoreProfile: true)
        }
        // 3. Fallback to external mirror folder if configured
        return tryRestoreFromExternalFolderIfPresent(context: context)
    }

    @MainActor
    private static func tryRestoreFromExternalFolderIfPresent(context: ModelContext) -> IronTrackRestoreSummary? {
        guard let folderURL = resolveExternalBackupFolder() else { return nil }
        let needsSecurity = folderURL.startAccessingSecurityScopedResource()
        defer {
            if needsSecurity { folderURL.stopAccessingSecurityScopedResource() }
        }
        let mirrorURL = folderURL.appendingPathComponent(externalMirrorFileName)
        guard fm.fileExists(atPath: mirrorURL.path),
              let data = try? Data(contentsOf: mirrorURL),
              let snapshot = try? decodeSnapshot(data),
              snapshot.hasUserData else {
            return nil
        }
        return restore(snapshot: snapshot, into: context, restoreProfile: true)
    }

    // MARK: - External Folder (iCloud Drive / Files) via Security-Scoped Bookmark

    static var externalBackupFolderName: String? {
        guard fm.fileExists(atPath: externalBookmarkURL.path) else { return nil }
        if let name = try? String(contentsOf: externalFolderNameURL, encoding: .utf8) {
            let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty { return trimmed }
        }
        return "Dossier externe configuré"
    }

    @MainActor
    static func saveExternalBackupFolder(url: URL, context: ModelContext) throws {
        let needsSecurity = url.startAccessingSecurityScopedResource()
        defer {
            if needsSecurity { url.stopAccessingSecurityScopedResource() }
        }
        // iOS bookmarkData MUST use empty options (`.withSecurityScope` is macOS-only).
        let bookmark = try url.bookmarkData(
            options: [],
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )
        try bookmark.write(to: externalBookmarkURL, options: .atomic)
        try url.lastPathComponent.write(to: externalFolderNameURL, atomically: true, encoding: .utf8)

        // Immediately write a full snapshot (with inline photos) to verify write access!
        if let data = exportBackupData(context: context) {
            let dest = url.appendingPathComponent(externalMirrorFileName)
            try data.write(to: dest, options: .atomic)
            lastExternalBackupDate = Date()
        }
    }

    @MainActor
    static func clearExternalBackupFolder() {
        try? fm.removeItem(at: externalBookmarkURL)
        try? fm.removeItem(at: externalFolderNameURL)
        lastExternalBackupDate = nil
    }

    private static func resolveExternalBackupFolder() -> URL? {
        guard let bookmarkData = try? Data(contentsOf: externalBookmarkURL) else { return nil }
        var isStale = false
        guard let url = try? URL(
            resolvingBookmarkData: bookmarkData,
            options: [],
            relativeTo: nil,
            bookmarkDataIsStale: &isStale
        ) else { return nil }
        if isStale {
            let needsSecurity = url.startAccessingSecurityScopedResource()
            defer {
                if needsSecurity { url.stopAccessingSecurityScopedResource() }
            }
            if let refreshed = try? url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil) {
                try? refreshed.write(to: externalBookmarkURL, options: .atomic)
            }
        }
        return url
    }

    @MainActor
    private static func writeToExternalBackupFolderIfConfigured(data: Data) {
        guard let folderURL = resolveExternalBackupFolder() else { return }
        let needsSecurity = folderURL.startAccessingSecurityScopedResource()
        defer {
            if needsSecurity { folderURL.stopAccessingSecurityScopedResource() }
        }
        let dest = folderURL.appendingPathComponent(externalMirrorFileName)
        do {
            try data.write(to: dest, options: .atomic)
            lastExternalBackupDate = Date()
        } catch {
            // Keep local backups intact if external folder is temporarily unavailable.
        }
    }

    // MARK: - Snapshot Construction & Restore Core

    @MainActor
    static func isDatabaseEmptyOfUserData(context: ModelContext) -> Bool {
        let sessions = (try? context.fetchCount(FetchDescriptor<WorkoutSession>())) ?? 0
        let meals = (try? context.fetchCount(FetchDescriptor<MealEntry>())) ?? 0
        let favs = (try? context.fetchCount(FetchDescriptor<FavoriteMeal>())) ?? 0
        let logs = (try? context.fetchCount(FetchDescriptor<BodyweightLog>())) ?? 0
        let reports = (try? context.fetchCount(FetchDescriptor<WeeklyAIReport>())) ?? 0
        let customExos = (try? context.fetchCount(FetchDescriptor<Exercise>(predicate: #Predicate<Exercise> { $0.isCustom }))) ?? 0
        return sessions == 0 && meals == 0 && favs == 0 && logs == 0 && reports == 0 && customExos == 0
    }

    private static func latestBackupHasUserData() -> Bool {
        if let latest = readSnapshot(from: latestBackupURL), latest.hasUserData {
            return true
        }
        return false
    }

    @MainActor
    private static func makeSnapshot(
        context: ModelContext,
        includeInlinePhotos: Bool,
        persistPhotoSidecars: Bool
    ) -> IronTrackBackupSnapshot {
        let profile = UserProfileStore.shared
        let profileDTO = IronTrackProfileDTO(
            bodyweightKg: profile.bodyweightKg,
            heightCm: profile.heightCm,
            age: profile.age,
            sexRaw: profile.sex.rawValue,
            nutritionGoalRaw: profile.nutritionGoal.rawValue,
            targetCalories: profile.targetCalories,
            targetProteinG: profile.targetProteinG,
            targetCarbsG: profile.targetCarbsG,
            targetFatG: profile.targetFatG,
            targetSodiumMg: profile.targetSodiumMg,
            targetPotassiumMg: profile.targetPotassiumMg,
            geminiModel: profile.geminiModel
        )

        let allExercises = (try? context.fetch(FetchDescriptor<Exercise>())) ?? []
        let customExerciseDTOs = allExercises
            .filter(\.isCustom)
            .map { ex in
                IronTrackExerciseDTO(
                    id: ex.id,
                    name: ex.name,
                    primaryMuscleRaw: ex.primaryMuscleRaw,
                    secondaryMusclesRaw: ex.secondaryMusclesRaw,
                    equipmentRaw: ex.equipmentRaw,
                    notes: ex.notes,
                    isCustom: ex.isCustom,
                    isTrending: ex.isTrending,
                    createdAt: ex.createdAt
                )
            }

        let allTemplates = (try? context.fetch(FetchDescriptor<WorkoutTemplate>())) ?? []
        let templateDTOs = allTemplates.map { tpl in
            IronTrackTemplateDTO(
                id: tpl.id,
                name: tpl.name,
                notes: tpl.notes,
                colorHex: tpl.colorHex,
                createdAt: tpl.createdAt,
                lastUsedAt: tpl.lastUsedAt,
                exercises: tpl.sortedExercises.map { ex in
                    IronTrackTemplateExerciseDTO(
                        id: ex.id,
                        exerciseId: ex.exerciseId,
                        exerciseName: ex.exerciseName,
                        order: ex.order,
                        defaultSets: ex.defaultSets,
                        defaultRestSeconds: ex.defaultRestSeconds,
                        targetReps: ex.targetReps,
                        notes: ex.notes
                    )
                }
            )
        }

        let allSessions = (try? context.fetch(FetchDescriptor<WorkoutSession>())) ?? []
        let sessionDTOs = allSessions.map { session in
            IronTrackSessionDTO(
                id: session.id,
                name: session.name,
                templateId: session.templateId,
                startedAt: session.startedAt,
                endedAt: session.endedAt,
                isCompleted: session.isCompleted,
                notes: session.notes,
                exercises: session.sortedExercises.map { ex in
                    IronTrackSessionExerciseDTO(
                        id: ex.id,
                        exerciseId: ex.exerciseId,
                        exerciseName: ex.exerciseName,
                        primaryMuscleRaw: ex.primaryMuscleRaw,
                        equipmentRaw: ex.equipmentRaw,
                        order: ex.order,
                        restSeconds: ex.restSeconds,
                        notes: ex.notes,
                        sets: ex.sortedSets.map { s in
                            IronTrackSetDTO(
                                id: s.id,
                                order: s.order,
                                weight: s.weight,
                                reps: s.reps,
                                rpe: s.rpe,
                                rir: s.rir,
                                setTypeRaw: s.setTypeRaw,
                                isCompleted: s.isCompleted,
                                isPR: s.isPR,
                                completedAt: s.completedAt
                            )
                        }
                    )
                }
            )
        }

        let allMeals = (try? context.fetch(FetchDescriptor<MealEntry>())) ?? []
        let mealDTOs = allMeals.map { meal -> IronTrackMealDTO in
            var sidecarName: String? = nil
            if let data = meal.photoData, !data.isEmpty {
                let fileName = "\(meal.id.uuidString).jpg"
                if persistPhotoSidecars {
                    let photoURL = mealPhotosDir.appendingPathComponent(fileName)
                    if !fm.fileExists(atPath: photoURL.path) {
                        try? data.write(to: photoURL, options: .atomic)
                    }
                }
                sidecarName = fileName
            }
            return IronTrackMealDTO(
                id: meal.id,
                name: meal.name,
                itemsSummary: meal.itemsSummary,
                calories: meal.calories,
                proteinG: meal.proteinG,
                carbsG: meal.carbsG,
                fatG: meal.fatG,
                sodiumMg: meal.sodiumMg,
                potassiumMg: meal.potassiumMg,
                servingGrams: meal.servingGrams,
                sourceRaw: meal.sourceRaw,
                mealSlotRaw: meal.mealSlotRaw,
                photoFileName: sidecarName,
                photoData: includeInlinePhotos ? meal.photoData : nil,
                date: meal.date
            )
        }

        let allFavorites = (try? context.fetch(FetchDescriptor<FavoriteMeal>())) ?? []
        let favDTOs = allFavorites.map { fav in
            IronTrackFavoriteMealDTO(
                id: fav.id,
                name: fav.name,
                itemsSummary: fav.itemsSummary,
                calories: fav.calories,
                proteinG: fav.proteinG,
                carbsG: fav.carbsG,
                fatG: fav.fatG,
                sodiumMg: fav.sodiumMg,
                potassiumMg: fav.potassiumMg,
                defaultGrams: fav.defaultGrams,
                mealSlotRaw: fav.mealSlotRaw,
                createdAt: fav.createdAt
            )
        }

        let allLogs = (try? context.fetch(FetchDescriptor<BodyweightLog>())) ?? []
        let logDTOs = allLogs.map { log in
            IronTrackBodyweightDTO(id: log.id, weightKg: log.weightKg, date: log.date, note: log.note)
        }

        let allReports = (try? context.fetch(FetchDescriptor<WeeklyAIReport>())) ?? []
        let reportDTOs = allReports.map { report in
            IronTrackAIReportDTO(
                id: report.id,
                weekStart: report.weekStart,
                weekEnd: report.weekEnd,
                createdAt: report.createdAt,
                modelUsed: report.modelUsed,
                markdownContent: report.markdownContent,
                statsSnapshotSummary: report.statsSnapshotSummary
            )
        }

        return IronTrackBackupSnapshot(
            schemaVersion: 1,
            appName: "IronTrack",
            exportedAt: Date(),
            profile: profileDTO,
            customExercises: customExerciseDTOs,
            templates: templateDTOs,
            sessions: sessionDTOs,
            meals: mealDTOs,
            favorites: favDTOs,
            bodyweightLogs: logDTOs,
            aiReports: reportDTOs
        )
    }

    @MainActor
    private static func restore(
        snapshot: IronTrackBackupSnapshot,
        into context: ModelContext,
        restoreProfile: Bool
    ) -> IronTrackRestoreSummary {
        var summary = IronTrackRestoreSummary()

        if restoreProfile {
            UserProfileStore.shared.applyBackup(snapshot.profile)
            summary.profileRestored = true
        }

        // Custom exercises (check unique String ID)
        let existingExos = (try? context.fetch(FetchDescriptor<Exercise>())) ?? []
        var existingExoIDs = Set(existingExos.map(\.id))
        for dto in snapshot.customExercises where !existingExoIDs.contains(dto.id) {
            let ex = Exercise(
                id: dto.id,
                name: dto.name,
                primaryMuscle: MuscleGroup(rawValue: dto.primaryMuscleRaw) ?? .chest,
                secondaryMuscles: dto.secondaryMusclesRaw.compactMap { MuscleGroup(rawValue: $0) },
                equipment: Equipment(rawValue: dto.equipmentRaw) ?? .barbell,
                notes: dto.notes,
                isCustom: dto.isCustom,
                isTrending: dto.isTrending,
                createdAt: dto.createdAt
            )
            context.insert(ex)
            existingExoIDs.insert(dto.id)
            summary.exercises += 1
        }

        // Templates
        let existingTemplates = (try? context.fetch(FetchDescriptor<WorkoutTemplate>())) ?? []
        var existingTemplateIDs = Set(existingTemplates.map(\.id))
        for dto in snapshot.templates where !existingTemplateIDs.contains(dto.id) {
            let tpl = WorkoutTemplate(
                id: dto.id,
                name: dto.name,
                notes: dto.notes,
                colorHex: dto.colorHex,
                createdAt: dto.createdAt,
                lastUsedAt: dto.lastUsedAt
            )
            context.insert(tpl)
            for exDTO in dto.exercises {
                let item = TemplateExercise(
                    id: exDTO.id,
                    exerciseId: exDTO.exerciseId,
                    exerciseName: exDTO.exerciseName,
                    order: exDTO.order,
                    defaultSets: exDTO.defaultSets,
                    defaultRestSeconds: exDTO.defaultRestSeconds,
                    targetReps: exDTO.targetReps,
                    notes: exDTO.notes
                )
                context.insert(item)
                tpl.exercises.append(item)
            }
            existingTemplateIDs.insert(dto.id)
            summary.templates += 1
        }

        // Sessions
        let existingSessions = (try? context.fetch(FetchDescriptor<WorkoutSession>())) ?? []
        var existingSessionIDs = Set(existingSessions.map(\.id))
        for dto in snapshot.sessions where !existingSessionIDs.contains(dto.id) {
            let session = WorkoutSession(
                id: dto.id,
                name: dto.name,
                templateId: dto.templateId,
                startedAt: dto.startedAt,
                endedAt: dto.endedAt,
                isCompleted: dto.isCompleted,
                notes: dto.notes
            )
            context.insert(session)
            for exDTO in dto.exercises {
                let sEx = SessionExercise(
                    id: exDTO.id,
                    exerciseId: exDTO.exerciseId,
                    exerciseName: exDTO.exerciseName,
                    primaryMuscle: MuscleGroup(rawValue: exDTO.primaryMuscleRaw) ?? .chest,
                    equipment: Equipment(rawValue: exDTO.equipmentRaw) ?? .barbell,
                    order: exDTO.order,
                    restSeconds: exDTO.restSeconds,
                    notes: exDTO.notes
                )
                context.insert(sEx)
                session.exercises.append(sEx)
                for setDTO in exDTO.sets {
                    let s = WorkoutSet(
                        id: setDTO.id,
                        order: setDTO.order,
                        weight: setDTO.weight,
                        reps: setDTO.reps,
                        rpe: setDTO.rpe,
                        rir: setDTO.rir,
                        setType: SetType(rawValue: setDTO.setTypeRaw) ?? .working,
                        isCompleted: setDTO.isCompleted,
                        isPR: setDTO.isPR,
                        completedAt: setDTO.completedAt
                    )
                    context.insert(s)
                    sEx.sets.append(s)
                }
            }
            existingSessionIDs.insert(dto.id)
            summary.sessions += 1
        }

        // Meals
        let existingMeals = (try? context.fetch(FetchDescriptor<MealEntry>())) ?? []
        var existingMealIDs = Set(existingMeals.map(\.id))
        for dto in snapshot.meals where !existingMealIDs.contains(dto.id) {
            var resolvedPhoto: Data? = dto.photoData
            if resolvedPhoto == nil, let sidecar = dto.photoFileName {
                let photoURL = mealPhotosDir.appendingPathComponent(sidecar)
                resolvedPhoto = try? Data(contentsOf: photoURL)
            } else if let data = dto.photoData, !data.isEmpty {
                let photoURL = mealPhotosDir.appendingPathComponent("\(dto.id.uuidString).jpg")
                if !fm.fileExists(atPath: photoURL.path) {
                    try? data.write(to: photoURL, options: .atomic)
                }
            }
            let meal = MealEntry(
                id: dto.id,
                name: dto.name,
                itemsSummary: dto.itemsSummary,
                calories: dto.calories,
                proteinG: dto.proteinG,
                carbsG: dto.carbsG,
                fatG: dto.fatG,
                sodiumMg: dto.sodiumMg,
                potassiumMg: dto.potassiumMg,
                servingGrams: dto.servingGrams,
                source: MealSource(rawValue: dto.sourceRaw) ?? .manual,
                mealSlot: MealSlot(rawValue: dto.mealSlotRaw) ?? .lunch,
                photoData: resolvedPhoto,
                date: dto.date
            )
            context.insert(meal)
            existingMealIDs.insert(dto.id)
            summary.meals += 1
        }

        // Favorites
        let existingFavs = (try? context.fetch(FetchDescriptor<FavoriteMeal>())) ?? []
        var existingFavIDs = Set(existingFavs.map(\.id))
        for dto in snapshot.favorites where !existingFavIDs.contains(dto.id) {
            let fav = FavoriteMeal(
                id: dto.id,
                name: dto.name,
                itemsSummary: dto.itemsSummary,
                calories: dto.calories,
                proteinG: dto.proteinG,
                carbsG: dto.carbsG,
                fatG: dto.fatG,
                sodiumMg: dto.sodiumMg,
                potassiumMg: dto.potassiumMg,
                defaultGrams: dto.defaultGrams,
                mealSlot: MealSlot(rawValue: dto.mealSlotRaw) ?? .lunch,
                createdAt: dto.createdAt
            )
            context.insert(fav)
            existingFavIDs.insert(dto.id)
            summary.favorites += 1
        }

        // Bodyweight logs
        let existingLogs = (try? context.fetch(FetchDescriptor<BodyweightLog>())) ?? []
        var existingLogIDs = Set(existingLogs.map(\.id))
        for dto in snapshot.bodyweightLogs where !existingLogIDs.contains(dto.id) {
            let log = BodyweightLog(id: dto.id, weightKg: dto.weightKg, date: dto.date, note: dto.note)
            context.insert(log)
            existingLogIDs.insert(dto.id)
            summary.bodyweightLogs += 1
        }

        // AI Reports
        let existingReports = (try? context.fetch(FetchDescriptor<WeeklyAIReport>())) ?? []
        var existingReportIDs = Set(existingReports.map(\.id))
        for dto in snapshot.aiReports where !existingReportIDs.contains(dto.id) {
            let report = WeeklyAIReport(
                id: dto.id,
                weekStart: dto.weekStart,
                weekEnd: dto.weekEnd,
                createdAt: dto.createdAt,
                modelUsed: dto.modelUsed,
                markdownContent: dto.markdownContent,
                statsSnapshotSummary: dto.statsSnapshotSummary
            )
            context.insert(report)
            existingReportIDs.insert(dto.id)
            summary.aiReports += 1
        }

        try? context.save()
        return summary
    }

    // MARK: - Helpers

    private static func encodeSnapshot(_ snapshot: IronTrackBackupSnapshot) -> Data? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try? encoder.encode(snapshot)
    }

    private static func decodeSnapshot(_ data: Data) throws -> IronTrackBackupSnapshot {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(IronTrackBackupSnapshot.self, from: data)
    }

    private static func readSnapshot(from url: URL) -> IronTrackBackupSnapshot? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? decodeSnapshot(data)
    }

    private static func pruneOldDailySnapshots() {
        guard let urls = try? fm.contentsOfDirectory(at: backupsDir, includingPropertiesForKeys: nil) else { return }
        let daily = urls
            .filter { $0.lastPathComponent.hasPrefix("backup-") && $0.pathExtension.lowercased() == "json" }
            .sorted { $0.lastPathComponent > $1.lastPathComponent }
        if daily.count > maxDailySnapshots {
            for old in daily.dropFirst(maxDailySnapshots) {
                try? fm.removeItem(at: old)
            }
        }
    }

    private static func fileModificationDate(_ url: URL) -> Date? {
        guard let attrs = try? fm.attributesOfItem(atPath: url.path) else { return nil }
        return attrs[.modificationDate] as? Date
    }
}
