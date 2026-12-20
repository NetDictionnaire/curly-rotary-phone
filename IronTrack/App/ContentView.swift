import SwiftUI

struct ContentView: View {
    @Environment(ActiveWorkoutViewModel.self) private var workoutVM
    @Environment(RestTimerService.self) private var restTimer

    @State private var selectedTab: Int = 0

    private var isRestTimerVisible: Bool {
        restTimer.isRunning || restTimer.remainingSeconds > 0
    }

    private var isMiniBarVisible: Bool {
        workoutVM.activeSession != nil && selectedTab != 0
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            ActiveWorkoutView(showsEmbeddedTimer: false)
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    floatingOverlay(for: 0)
                }
                .tabItem {
                    Label("Séance", systemImage: "dumbbell.fill")
                }
                .tag(0)

            TemplatesView {
                switchToWorkoutTab()
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                floatingOverlay(for: 1)
            }
            .tabItem {
                Label("Programmes", systemImage: "list.bullet.clipboard.fill")
            }
            .tag(1)

            ExerciseLibraryView()
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    floatingOverlay(for: 2)
                }
                .tabItem {
                    Label("Exercices", systemImage: "magnifyingglass")
                }
                .tag(2)

            StatsDashboardView()
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    floatingOverlay(for: 3)
                }
                .tabItem {
                    Label("Stats", systemImage: "chart.line.uptrend.xyaxis")
                }
                .tag(3)

            HistoryView()
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    floatingOverlay(for: 4)
                }
                .tabItem {
                    Label("Historique", systemImage: "clock.arrow.circlepath")
                }
                .tag(4)
        }
        .tint(AppTheme.accent)
        .background(AppTheme.background.ignoresSafeArea())
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: isRestTimerVisible)
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: isMiniBarVisible)
    }

    @ViewBuilder
    private func floatingOverlay(for tab: Int) -> some View {
        let showTimer = isRestTimerVisible
        let showMiniBar = workoutVM.activeSession != nil && tab != 0 && selectedTab == tab

        if showTimer || showMiniBar {
            VStack(spacing: 8) {
                if showTimer {
                    RestTimerBannerView()
                }
                if showMiniBar {
                    ActiveWorkoutMiniBar {
                        switchToWorkoutTab()
                    }
                }
            }
            .padding(.top, 6)
            .padding(.bottom, 8)
        }
    }

    private func switchToWorkoutTab() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            selectedTab = 0
        }
    }
}
