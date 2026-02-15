import SwiftUI
import SwiftData

struct RootView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @Query(sort: [SortDescriptor(\Habit.createdAt, order: .forward)]) private var habits: [Habit]

    var body: some View {
        Group {
            if needsOnboarding {
                OnboardingFlowView {
                    hasCompletedOnboarding = true
                }
                .transition(.opacity.combined(with: .scale(scale: 0.99)))
            } else {
                RootTabView()
                    .transition(.opacity)
            }
        }
        .background(AppTheme.background)
        .animation(.easeInOut(duration: 0.28), value: needsOnboarding)
    }

    private var needsOnboarding: Bool {
        !hasCompletedOnboarding || habits.filter(\.active).isEmpty
    }
}
