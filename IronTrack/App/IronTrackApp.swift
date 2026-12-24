import SwiftUI
import SwiftData
import UIKit

@main
struct IronTrackApp: App {
    let modelContainer: ModelContainer
    private let schema: Schema

    @Environment(\.scenePhase) private var scenePhase
    @State private var workoutVM = ActiveWorkoutViewModel()
    @State private var restTimer = RestTimerService()
    @State private var didBootstrap = false

    init() {
        let appSchema = Schema([
            Exercise.self,
            WorkoutTemplate.self,
            TemplateExercise.self,
            WorkoutSession.self,
            SessionExercise.self,
            WorkoutSet.self,
            MealEntry.self,
            FavoriteMeal.self,
            BodyweightLog.self,
            WeeklyAIReport.self
        ])
        self.schema = appSchema
        self.modelContainer = IronTrackBackupManager.makeModelContainer(schema: appSchema)

        Self.configureAppearance()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(workoutVM)
                .environment(restTimer)
                .preferredColorScheme(.dark)
                .tint(AppTheme.accent)
                .onAppear {
                    bootstrapIfNeeded()
                }
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .inactive || newPhase == .background {
                        let context = modelContainer.mainContext
                        try? context.save()
                        IronTrackBackupManager.saveAutoBackup(context: context, forceDailyCheck: true)
                    }
                }
        }
        .modelContainer(modelContainer)
    }

    @MainActor
    private func bootstrapIfNeeded() {
        guard !didBootstrap else { return }
        didBootstrap = true

        let context = modelContainer.mainContext
        IronTrackBackupManager.bootstrapRecoveryIfNeeded(schema: schema, context: context)
        DataSeeder.seedIfNeeded(context: context)
        workoutVM.resumeUnfinishedSessionIfNeeded(context: context)
        IronTrackBackupManager.markBootstrapFinishedAndSaveInitialBackup(context: context)
    }

    private static func configureAppearance() {
        let backgroundColor = UIColor(red: 11 / 255, green: 11 / 255, blue: 15 / 255, alpha: 1)
        let surfaceColor = UIColor(red: 21 / 255, green: 21 / 255, blue: 28 / 255, alpha: 0.96)
        let accentColor = UIColor(red: 48 / 255, green: 209 / 255, blue: 88 / 255, alpha: 1)
        let mutedColor = UIColor(red: 152 / 255, green: 152 / 255, blue: 166 / 255, alpha: 1)
        let primaryTextColor = UIColor(red: 245 / 255, green: 245 / 255, blue: 247 / 255, alpha: 1)
        let borderColor = UIColor(red: 44 / 255, green: 44 / 255, blue: 58 / 255, alpha: 0.7)

        let tabAppearance = UITabBarAppearance()
        tabAppearance.configureWithOpaqueBackground()
        tabAppearance.backgroundColor = surfaceColor
        tabAppearance.shadowColor = borderColor

        let normalAttrs: [NSAttributedString.Key: Any] = [.foregroundColor: mutedColor]
        let selectedAttrs: [NSAttributedString.Key: Any] = [.foregroundColor: accentColor]

        [tabAppearance.stackedLayoutAppearance,
         tabAppearance.inlineLayoutAppearance,
         tabAppearance.compactInlineLayoutAppearance].forEach { itemAppearance in
            itemAppearance.normal.iconColor = mutedColor
            itemAppearance.normal.titleTextAttributes = normalAttrs
            itemAppearance.selected.iconColor = accentColor
            itemAppearance.selected.titleTextAttributes = selectedAttrs
        }

        UITabBar.appearance().standardAppearance = tabAppearance
        UITabBar.appearance().scrollEdgeAppearance = tabAppearance
        UITabBar.appearance().tintColor = accentColor
        UITabBar.appearance().unselectedItemTintColor = mutedColor

        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithOpaqueBackground()
        navAppearance.backgroundColor = backgroundColor
        navAppearance.shadowColor = .clear
        navAppearance.titleTextAttributes = [.foregroundColor: primaryTextColor]
        navAppearance.largeTitleTextAttributes = [.foregroundColor: primaryTextColor]

        UINavigationBar.appearance().standardAppearance = navAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navAppearance
        UINavigationBar.appearance().compactAppearance = navAppearance
        UINavigationBar.appearance().tintColor = accentColor
    }
}
