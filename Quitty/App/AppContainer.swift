import Foundation
import Combine

@MainActor
final class AppContainer: ObservableObject {
    let loggingService: LoggingServiceProtocol
    let statsService: StatsServiceProtocol
    let chartDataService: ChartDataServiceProtocol
    let taperService: TaperServiceProtocol
    let insightService: InsightServiceProtocol
    let notificationService: NotificationServiceProtocol
    let exportService: ExportServiceProtocol

    let homeViewModel: HomeViewModel
    let insightsViewModel: InsightsViewModel
    let statsViewModel: StatsViewModel
    let settingsViewModel: SettingsViewModel

    init() {
        let stats = StatsService()
        let logging = LoggingService()
        let chartData = ChartDataService(statsService: stats)
        let taper = TaperService()
        let ruleEngine = RuleBasedInsightEngine(statsService: stats)
        let aiEngine = AppleIntelligenceInsightEngine(fallbackEngine: ruleEngine)
        let insight = InsightService(ruleBasedEngine: ruleEngine, appleEngine: aiEngine)
        let notifications = NotificationService()
        let export = ExportService()

        self.loggingService = logging
        self.statsService = stats
        self.chartDataService = chartData
        self.taperService = taper
        self.insightService = insight
        self.notificationService = notifications
        self.exportService = export

        self.homeViewModel = HomeViewModel(loggingService: logging, statsService: stats)
        self.insightsViewModel = InsightsViewModel(insightService: insight)
        self.statsViewModel = StatsViewModel(statsService: stats, exportService: export)
        self.settingsViewModel = SettingsViewModel(notificationService: notifications)
    }

    func makeHabitDetailViewModel() -> HabitDetailViewModel {
        HabitDetailViewModel(
            statsService: statsService,
            chartService: chartDataService,
            loggingService: loggingService
        )
    }

    func makeTaperPlanViewModel() -> TaperPlanViewModel {
        TaperPlanViewModel(taperService: taperService)
    }
}
