import SwiftUI

struct RootTabView: View {
    @EnvironmentObject private var container: AppContainer

    var body: some View {
        TabView {
            NavigationStack {
                HomeDashboardView(viewModel: container.homeViewModel)
            }
            .tabItem {
                Label("Home", systemImage: "house.fill")
            }

            NavigationStack {
                InsightsView(viewModel: container.insightsViewModel)
            }
            .tabItem {
                Label("Insights", systemImage: "lightbulb.2.fill")
            }

            NavigationStack {
                StatsView(viewModel: container.statsViewModel)
            }
            .tabItem {
                Label("Progress", systemImage: "chart.xyaxis.line")
            }

            NavigationStack {
                SettingsView(viewModel: container.settingsViewModel)
            }
            .tabItem {
                Label("Settings", systemImage: "gearshape.fill")
            }
        }
        .tint(AppTheme.accent)
    }
}
