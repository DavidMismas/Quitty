import SwiftUI

struct QuickLogCardView: View {
    let quickAddLabel: String
    let isDurationHabit: Bool
    let hasActiveTimer: Bool
    let onQuickAdd: () -> Void
    let onCustom: () -> Void
    let onUrge: () -> Void
    let onStartTimer: () -> Void
    let onStopTimer: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Log now")
                .font(.headline)

            HStack(spacing: 10) {
                Button(action: onQuickAdd) {
                    Label(quickAddLabel, systemImage: "plus.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(AppTheme.accent)
                .onLongPressGesture(minimumDuration: 0.4) {
                    onCustom()
                }

                Button("More", action: onCustom)
                    .buttonStyle(.bordered)

                Button("Craving", action: onUrge)
                    .buttonStyle(.bordered)
            }

            if isDurationHabit {
                HStack(spacing: 10) {
                    if hasActiveTimer {
                        Button {
                            onStopTimer()
                        } label: {
                            Label("Stop timer", systemImage: "stop.circle.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(AppTheme.warning)
                    } else {
                        Button {
                            onStartTimer()
                        } label: {
                            Label("Start timer", systemImage: "play.circle.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                    }
                }
                .font(.subheadline)
            }
        }
        .accessibilityElement(children: .contain)
    }
}
