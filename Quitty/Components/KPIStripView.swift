import SwiftUI

struct KPIStripView: View {
    let adherence: Double
    let average: Double
    let streak: Int
    let unit: Unit

    var body: some View {
        HStack(spacing: 12) {
            KPIItemView(
                title: "On target (7 days)",
                value: "\(adherence.formattedValue(maxFractionDigits: 0))%",
                accessibilityLabel: "On target days in seven days \(adherence.formattedValue(maxFractionDigits: 0)) percent"
            )

            KPIItemView(
                title: "Daily average",
                value: average.formattedWithUnit(unit),
                accessibilityLabel: "Seven day average \(average.formattedWithUnit(unit))"
            )

            KPIItemView(
                title: "Current run",
                value: "\(streak)d",
                accessibilityLabel: "Current run under goal \(streak) days"
            )
        }
    }
}

private struct KPIItemView: View {
    let title: String
    let value: String
    let accessibilityLabel: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.system(.title3, design: .rounded).weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(AppTheme.textPrimary)
            Text(title)
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
    }
}
