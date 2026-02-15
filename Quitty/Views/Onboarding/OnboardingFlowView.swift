import SwiftUI
import SwiftData

struct OnboardingFlowView: View {
    enum Mode {
        case firstHabit
        case additionalHabit

        var title: String {
            switch self {
            case .firstHabit: "TaperLab"
            case .additionalHabit: "Add Habit"
            }
        }

        var primaryCTA: String {
            switch self {
            case .firstHabit: "Save and Start"
            case .additionalHabit: "Save Habit"
            }
        }

        var shouldPromptNotifications: Bool {
            self == .firstHabit
        }
    }

    let mode: Mode
    let onComplete: () -> Void

    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var container: AppContainer
    @StateObject private var viewModel = OnboardingViewModel()

    @State private var showOptionalOptions = false
    @State private var showPostCreatePrompt = false
    @State private var createdHabit: Habit?

    init(mode: Mode = .firstHabit, onComplete: @escaping () -> Void) {
        self.mode = mode
        self.onComplete = onComplete
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    quickSetupCard
                    optionalCard
                    safetyCard

                    Button(action: createHabit) {
                        Text(mode.primaryCTA)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(AppTheme.accent)
                    .disabled(!viewModel.canCreateHabit)
                }
                .padding(20)
            }
            .background(AppTheme.background)
            .navigationTitle(mode.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if mode == .additionalHabit {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close") { onComplete() }
                    }
                }
            }
            .alert("Turn on reminders?", isPresented: $showPostCreatePrompt) {
                Button("Not now") { onComplete() }
                Button("Enable") {
                    Task {
                        let granted = await container.notificationService.requestAuthorization()
                        if granted, let createdHabit {
                            _ = await container.notificationService.scheduleDailyCheckIn(for: createdHabit, hour: 20, minute: 0)
                        }
                        onComplete()
                    }
                }
            } message: {
                Text("You can change reminders later in Settings.")
            }
        }
    }

    private var quickSetupCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                Text("Quick setup")
                    .font(.headline)

                Picker("I want to track", selection: $viewModel.selectedPreset) {
                    ForEach(PresetType.defaultPresets) { preset in
                        Label(preset.title, systemImage: preset.iconName).tag(preset)
                    }
                }

                if viewModel.selectedPreset == .custom {
                    TextField("Habit name", text: $viewModel.customName)
                        .textInputAutocapitalization(.words)
                }

                Picker("I want to", selection: $viewModel.goalMode) {
                    Text("Cut down").tag(GoalMode.reduce)
                    Text("Stop").tag(GoalMode.quit)
                }
                .pickerStyle(.segmented)

                if viewModel.selectedPreset == .custom {
                    Picker("Track style", selection: customTrackingBinding) {
                        Text("Times / day").tag(CustomTrackingOption.timesPerDay)
                        Text("Times / week").tag(CustomTrackingOption.timesPerWeek)
                        Text("Hours / day").tag(CustomTrackingOption.hoursPerDay)
                    }
                    .pickerStyle(.segmented)
                } else {
                    Picker("Measure by", selection: trackingKindBinding) {
                        Text("Times").tag(TrackingKind.times)
                        Text("Time").tag(TrackingKind.duration)
                    }
                    .pickerStyle(.segmented)

                    Picker("Per", selection: trackingCadenceBinding) {
                        Text("Day").tag(TrackingCadence.day)
                        Text("Week").tag(TrackingCadence.week)
                    }
                    .pickerStyle(.segmented)
                }

                Stepper(value: $viewModel.baselineValue, in: viewModel.amountRange, step: viewModel.stepSize) {
                    Text("Usually now (per \(viewModel.measurementType.periodLabel)): \(displayAmount(viewModel.baselineValue))")
                }

                if viewModel.goalMode == .reduce {
                    Stepper(value: $viewModel.targetValue, in: viewModel.amountRange, step: viewModel.stepSize) {
                        Text("Next goal (per \(viewModel.measurementType.periodLabel)): \(displayAmount(viewModel.targetValue))")
                    }
                } else {
                    Text("Next goal (per \(viewModel.measurementType.periodLabel)): 0")
                        .font(.subheadline)
                }
            }
        }
    }

    private var optionalCard: some View {
        CardContainer {
            DisclosureGroup(isExpanded: $showOptionalOptions) {
                VStack(alignment: .leading, spacing: 12) {
                    Stepper(value: $viewModel.quickAddAmount, in: 1...120, step: viewModel.stepSize) {
                        Text("Quick add button: \(displayAmount(viewModel.quickAddAmount))")
                    }

                    Toggle("Watch first before changing goal", isOn: $viewModel.baselinePhaseEnabled)
                    if viewModel.baselinePhaseEnabled {
                        Stepper(value: $viewModel.baselinePhaseDays, in: 3...21) {
                            Text("Watch for \(viewModel.baselinePhaseDays) days")
                        }
                    }

                    if viewModel.showTaperOptions {
                        Divider()
                        Toggle("Use an automatic weekly step-down", isOn: $viewModel.taperEnabled)
                        if viewModel.taperEnabled {
                            Picker("Speed", selection: $viewModel.taperPace) {
                                Text("Slow").tag(10.0)
                                Text("Steady").tag(15.0)
                                Text("Fast").tag(20.0)
                                Text("Very fast").tag(25.0)
                            }
                            .pickerStyle(.segmented)

                            Toggle("Use finish date", isOn: $viewModel.taperTargetDateEnabled)
                            if viewModel.taperTargetDateEnabled {
                                DatePicker("Finish date", selection: $viewModel.taperTargetDate, displayedComponents: .date)
                            }
                        }
                    }

                    TextField("Notes", text: $viewModel.notes, axis: .vertical)
                        .lineLimit(2...4)
                }
                .padding(.top, 8)
            } label: {
                Text("Extra options (optional)")
                    .font(.headline)
            }
        }
    }

    private var safetyCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 6) {
                Text("Safety")
                    .font(.headline)
                Text("This app helps with self-tracking and planning. It is not a medical device.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                Text("For caffeine withdrawal concerns, consult a professional if needed.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
    }

    private func createHabit() {
        if let habit = viewModel.createHabit(in: modelContext, taperService: container.taperService) {
            createdHabit = habit
            if mode.shouldPromptNotifications {
                showPostCreatePrompt = true
            } else {
                onComplete()
            }
        }
    }

    private func displayAmount(_ value: Double) -> String {
        if viewModel.measurementType.isDuration {
            return value.formattedWithUnit(.minutes)
        }
        if viewModel.selectedPreset == .coffee {
            return value.formattedValue(maxFractionDigits: 0) + " cups"
        }
        return value.formattedValue(maxFractionDigits: 0) + " times"
    }

    private var trackingKindBinding: Binding<TrackingKind> {
        Binding {
            viewModel.measurementType.isDuration ? .duration : .times
        } set: { newValue in
            viewModel.measurementType = measurementType(kind: newValue, cadence: trackingCadenceBinding.wrappedValue)
        }
    }

    private var trackingCadenceBinding: Binding<TrackingCadence> {
        Binding {
            viewModel.measurementType.isWeekly ? .week : .day
        } set: { newValue in
            viewModel.measurementType = measurementType(kind: trackingKindBinding.wrappedValue, cadence: newValue)
        }
    }

    private func measurementType(kind: TrackingKind, cadence: TrackingCadence) -> MeasurementType {
        switch (kind, cadence) {
        case (.times, .day): return .countPerDay
        case (.times, .week): return .countPerWeek
        case (.duration, .day): return .durationPerDay
        case (.duration, .week): return .durationPerWeek
        }
    }

    private var customTrackingBinding: Binding<CustomTrackingOption> {
        Binding {
            switch viewModel.measurementType {
            case .countPerWeek:
                return .timesPerWeek
            case .durationPerDay:
                return .hoursPerDay
            case .countPerDay, .durationPerWeek:
                return .timesPerDay
            }
        } set: { newValue in
            switch newValue {
            case .timesPerDay:
                viewModel.measurementType = .countPerDay
            case .timesPerWeek:
                viewModel.measurementType = .countPerWeek
            case .hoursPerDay:
                viewModel.measurementType = .durationPerDay
            }
        }
    }

    private enum TrackingKind: Hashable {
        case times
        case duration
    }

    private enum TrackingCadence: Hashable {
        case day
        case week
    }

    private enum CustomTrackingOption: Hashable {
        case timesPerDay
        case timesPerWeek
        case hoursPerDay
    }
}
