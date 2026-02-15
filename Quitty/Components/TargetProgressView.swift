import SwiftUI

struct TargetProgressView: View {
    let progress: Double
    let remaining: Double
    let unit: Unit

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ProgressView(value: min(max(progress, 0), 1))
                .tint(remaining >= 0 ? AppTheme.success : AppTheme.warning)

            Text(remainingText)
                .font(.subheadline)
                .foregroundStyle(remaining >= 0 ? AppTheme.textPrimary : AppTheme.warning)
                .accessibilityLabel(remainingAccessibility)
        }
    }

    private var remainingText: String {
        if remaining >= 0 {
            return "\(remaining.formattedWithUnit(unit)) left"
        }
        return "\((-remaining).formattedWithUnit(unit)) above today's goal"
    }

    private var remainingAccessibility: String {
        if remaining >= 0 {
            return "Remaining allowance \(remaining.formattedWithUnit(unit))"
        }
        return "Above today's goal by \((-remaining).formattedWithUnit(unit))"
    }
}
