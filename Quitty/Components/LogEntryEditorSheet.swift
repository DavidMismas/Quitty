import SwiftUI

struct LogEntryEditorSheet: View {
    let title: String
    let unit: Unit
    let includeAmount: Bool
    let initialAmount: Double
    let initialTimestamp: Date
    let initialTriggerTag: String
    let initialMood: Int
    let initialNote: String
    let onSave: (_ amount: Double, _ timestamp: Date, _ triggerTag: String?, _ moodScore: Int?, _ note: String?) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var amountText: String
    @State private var timestamp: Date
    @State private var triggerTag: String
    @State private var moodScore: Int
    @State private var note: String

    init(
        title: String,
        unit: Unit,
        includeAmount: Bool = true,
        initialAmount: Double,
        initialTimestamp: Date,
        initialTriggerTag: String = "",
        initialMood: Int = 3,
        initialNote: String = "",
        onSave: @escaping (_ amount: Double, _ timestamp: Date, _ triggerTag: String?, _ moodScore: Int?, _ note: String?) -> Void
    ) {
        self.title = title
        self.unit = unit
        self.includeAmount = includeAmount
        self.initialAmount = initialAmount
        self.initialTimestamp = initialTimestamp
        self.initialTriggerTag = initialTriggerTag
        self.initialMood = initialMood
        self.initialNote = initialNote
        self.onSave = onSave

        _amountText = State(initialValue: initialAmount > 0 ? String(initialAmount) : "")
        _timestamp = State(initialValue: initialTimestamp)
        _triggerTag = State(initialValue: initialTriggerTag)
        _moodScore = State(initialValue: initialMood)
        _note = State(initialValue: initialNote)
    }

    var body: some View {
        NavigationStack {
            Form {
                if includeAmount {
                    Section("How much") {
                        TextField("Amount", text: $amountText)
                            .keyboardType(.decimalPad)
                        Text("Unit: \(unit.shortLabel)")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }

                Section("When") {
                    DatePicker("Date and time", selection: $timestamp)
                }

                Section("Optional details") {
                    TextField("What triggered it?", text: $triggerTag)
                    Picker("How did you feel?", selection: $moodScore) {
                        Text("1").tag(1)
                        Text("2").tag(2)
                        Text("3").tag(3)
                        Text("4").tag(4)
                        Text("5").tag(5)
                    }
                    TextField("Notes", text: $note, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let parsedAmount = Double(amountText.replacingOccurrences(of: ",", with: ".")) ?? initialAmount
                        onSave(includeAmount ? parsedAmount : 0, timestamp, triggerTag.nilIfEmpty, moodScore, note.nilIfEmpty)
                        dismiss()
                    }
                    .disabled(includeAmount && (Double(amountText.replacingOccurrences(of: ",", with: ".")) == nil))
                }
            }
        }
    }
}

private extension String {
    var nilIfEmpty: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
