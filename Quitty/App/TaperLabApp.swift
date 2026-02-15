import SwiftUI
import SwiftData

@main
struct TaperLabApp: App {
    @StateObject private var container = AppContainer()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(container)
                .preferredColorScheme(.light)
        }
        .modelContainer(for: [Habit.self, LogEntry.self, TaperPlan.self, TaperStep.self, Insight.self, Reminder.self])
    }
}
