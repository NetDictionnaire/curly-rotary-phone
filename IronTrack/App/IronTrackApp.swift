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
        let backgroundColor = UIColor(red: 6 / 255, green: 7 / 255, blue: 10 / 255, alpha: 1)
        let surfaceColor = UIColor(red: 14 / 255, green: 16 / 255, blue: 23 / 255, alpha: 0.92)
        let accentColor = UIColor(red: 50 / 255, green: 245 / 255, blue: 122 / 255, alpha: 1)
        let mutedColor = UIColor(red: 138 / 255, green: 145 / 255, blue: 166 / 255, alpha: 1)
        let primaryTextColor = UIColor(red: 246 / 255, green: 248 / 255, blue: 252 / 255, alpha: 1)
        let borderColor = UIColor(red: 255 / 255, green: 255 / 255, blue: 255 / 255, alpha: 0.08)

        let tabAppearance = UITabBarAppearance()
        tabAppearance.configureWithDefaultBackground()
        tabAppearance.backgroundEffect = UIBlurEffect(style: .systemChromeMaterialDark)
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
        navAppearance.configureWithTransparentBackground()
        navAppearance.backgroundEffect = UIBlurEffect(style: .systemUltraThinMaterialDark)
        navAppearance.backgroundColor = backgroundColor.withAlphaComponent(0.55)
        navAppearance.shadowColor = .clear
        navAppearance.titleTextAttributes = [.foregroundColor: primaryTextColor]
        navAppearance.largeTitleTextAttributes = [.foregroundColor: primaryTextColor]

        UINavigationBar.appearance().standardAppearance = navAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navAppearance
        UINavigationBar.appearance().compactAppearance = navAppearance
        UINavigationBar.appearance().tintColor = accentColor
    }
}
