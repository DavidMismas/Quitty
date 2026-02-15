import SwiftUI

struct InsightCardView: View {
    let insight: Insight

    var body: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(insight.title)
                        .font(.headline)
                    Spacer()
                    Text(insight.engineType.displayTitle)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Text(insight.summary)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)

                sectionTitle("FINDING")
                ForEach(insight.findings.indices, id: \.self) { index in
                    Text(insight.findings[index])
                        .font(.body)
                }

                sectionTitle("EVIDENCE")
                ForEach(insight.evidencePoints.indices, id: \.self) { index in
                    Text("- \(insight.evidencePoints[index])")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                sectionTitle("SUGGESTION")
                ForEach(insight.recommendations.indices, id: \.self) { index in
                    Text("\(index + 1). \(insight.recommendations[index])")
                        .font(.subheadline)
                }

                Text("Time used: \(DateFormatter.shortDate.string(from: insight.dataWindowStart)) - \(DateFormatter.shortDate.string(from: insight.dataWindowEnd))")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textTertiary)
            }
        }
        .accessibilityElement(children: .contain)
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.caption.weight(.bold))
            .foregroundStyle(AppTheme.textSecondary)
    }
}
