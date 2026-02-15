import SwiftUI

struct RootTabView: View {
    @EnvironmentObject private var container: AppContainer
    @State private var selectedTab: Tab = .home
    @State private var activationToken: Int = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                TabAnimatedContent(activationID: selectedTab == .home ? activationToken : -1) {
                    HomeDashboardView(viewModel: container.homeViewModel)
                }
            }
            .tag(Tab.home)
            .tabItem {
                Label("Home", systemImage: "house.fill")
            }

            NavigationStack {
                TabAnimatedContent(activationID: selectedTab == .insights ? activationToken : -1) {
                    InsightsView(viewModel: container.insightsViewModel)
                }
            }
            .tag(Tab.insights)
            .tabItem {
                Label("Insights", systemImage: "lightbulb.2.fill")
            }

            NavigationStack {
                TabAnimatedContent(activationID: selectedTab == .progress ? activationToken : -1) {
                    StatsView(viewModel: container.statsViewModel)
                }
            }
            .tag(Tab.progress)
            .tabItem {
                Label("Progress", systemImage: "chart.xyaxis.line")
            }

            NavigationStack {
                TabAnimatedContent(activationID: selectedTab == .settings ? activationToken : -1) {
                    SettingsView(viewModel: container.settingsViewModel)
                }
            }
            .tag(Tab.settings)
            .tabItem {
                Label("Settings", systemImage: "gearshape.fill")
            }
        }
        .tint(AppTheme.accent)
        .onChange(of: selectedTab) { _, _ in
            activationToken += 1
        }
    }

    private enum Tab: Hashable {
        case home
        case insights
        case progress
        case settings
    }
}

private struct TabAnimatedContent<Content: View>: View {
    let activationID: Int
    let content: Content

    @State private var isVisible = false

    init(activationID: Int, @ViewBuilder content: () -> Content) {
        self.activationID = activationID
        self.content = content()
    }

    var body: some View {
        content
            .opacity(isVisible ? 1 : 0.96)
            .offset(y: isVisible ? 0 : 8)
            .onAppear {
                if activationID >= 0 {
                    runAnimation()
                } else {
                    isVisible = true
                }
            }
            .onChange(of: activationID) { _, newValue in
                guard newValue >= 0 else {
                    isVisible = true
                    return
                }
                runAnimation()
            }
    }

    private func runAnimation() {
        isVisible = false
        DispatchQueue.main.async {
            withAnimation(.easeOut(duration: 0.28)) {
                isVisible = true
            }
        }
    }
}
