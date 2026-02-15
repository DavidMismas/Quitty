import XCTest
@testable import Quitty

final class TaperServiceTests: XCTestCase {
    private let calendar = Calendar(identifier: .gregorian)

    func testGenerateStepsWithPaceReducesUntilTarget() {
        let service = TaperService()
        let startDate = date(2026, 1, 1)

        let steps = service.generateSteps(
            baseline: 4,
            target: 1,
            pacePercentPerWeek: 25,
            startDate: startDate,
            targetDate: nil
        )

        XCTAssertEqual(steps.first?.targetValue, 4)
        XCTAssertEqual(steps.last?.targetValue, 1)
        XCTAssertGreaterThan(steps.count, 3)

        for index in 1..<steps.count {
            XCTAssertLessThanOrEqual(steps[index].targetValue, steps[index - 1].targetValue)
        }
    }

    func testGenerateStepsRespectsTargetDateCompression() {
        let service = TaperService()
        let startDate = date(2026, 1, 1)
        let targetDate = date(2026, 1, 29) // 4 weeks

        let steps = service.generateSteps(
            baseline: 6,
            target: 0,
            pacePercentPerWeek: 10,
            startDate: startDate,
            targetDate: targetDate
        )

        XCTAssertEqual(steps.count, 5)
        XCTAssertEqual(steps.first?.weekIndex, 0)
        XCTAssertEqual(steps.last?.weekIndex, 4)
        XCTAssertEqual(steps.last?.targetValue, 0)
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day)) ?? .now
    }
}
