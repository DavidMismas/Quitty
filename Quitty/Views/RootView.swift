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
            } else {
                RootTabView()
            }
        }
        .background(AppTheme.background)
    }

    private var needsOnboarding: Bool {
        !hasCompletedOnboarding || habits.filter(\.active).isEmpty
    }
}
