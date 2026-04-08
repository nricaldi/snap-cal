import SwiftUI

struct EventEditorView: View {
    @Binding var draft: EventDraft

    private let calendar = Calendar.current

    var body: some View {
        Form {
            Section("Details") {
                TextField("Title", text: $draft.title)
                TextField("Location", text: $draft.location)
                TextField("Notes", text: $draft.notes, axis: .vertical)
                    .lineLimit(3...6)
            }

            Section("Date") {
                Toggle("Has date", isOn: hasDateBinding)

                if draft.date != nil {
                    DatePicker("Date", selection: dateBinding, displayedComponents: [.date])
                    Toggle("All-day", isOn: allDayBinding)
                }
            }

            if draft.date != nil && !draft.isAllDay {
                Section("Time") {
                    Toggle("Has start time", isOn: hasStartTimeBinding)
                    if draft.startTime != nil {
                        DatePicker("Start", selection: startTimeBinding, displayedComponents: [.hourAndMinute])
                    }

                    Toggle("Has end time", isOn: hasEndTimeBinding)
                    if draft.endTime != nil {
                        DatePicker("End", selection: endTimeBinding, displayedComponents: [.hourAndMinute])
                    }
                }
            }

            if let sourceNotes = draft.sourceNotes, sourceNotes != draft.notes {
                Section("OCR Context") {
                    Text(sourceNotes)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            if draft.validationState != .valid {
                Section {
                    Text(validationMessage)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
        }
        .navigationTitle("Event")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var validationMessage: String {
        switch draft.validationState {
        case .valid:
            return ""
        case .missingDate:
            return "Add a date before saving this event to Calendar."
        case .missingStartTime:
            return "Add a start time or mark this event as all-day."
        case .invalidTimeRange:
            return "The end time must be later than the start time."
        }
    }

    private var hasDateBinding: Binding<Bool> {
        Binding(
            get: { draft.date != nil },
            set: { hasDate in
                if hasDate {
                    draft.date = draft.date ?? calendar.dateComponents([.year, .month, .day], from: .now)
                    if draft.startTime == nil && draft.endTime == nil {
                        draft.isAllDay = true
                    }
                } else {
                    draft.date = nil
                    draft.startTime = nil
                    draft.endTime = nil
                }
            }
        )
    }

    private var allDayBinding: Binding<Bool> {
        Binding(
            get: { draft.isAllDay },
            set: { isAllDay in
                draft.isAllDay = isAllDay
                if isAllDay {
                    draft.startTime = nil
                    draft.endTime = nil
                }
            }
        )
    }

    private var hasStartTimeBinding: Binding<Bool> {
        Binding(
            get: { draft.startTime != nil },
            set: { hasStartTime in
                if hasStartTime {
                    draft.startTime = draft.startTime ?? DateComponents(hour: 9, minute: 0)
                    draft.isAllDay = false
                } else {
                    draft.startTime = nil
                    draft.endTime = nil
                }
            }
        )
    }

    private var hasEndTimeBinding: Binding<Bool> {
        Binding(
            get: { draft.endTime != nil },
            set: { hasEndTime in
                if hasEndTime {
                    draft.endTime = draft.endTime ?? DateComponents(hour: 10, minute: 0)
                    draft.isAllDay = false
                } else {
                    draft.endTime = nil
                }
            }
        )
    }

    private var dateBinding: Binding<Date> {
        Binding(
            get: {
                calendar.date(from: draft.date ?? calendar.dateComponents([.year, .month, .day], from: .now)) ?? .now
            },
            set: { newDate in
                draft.date = calendar.dateComponents([.year, .month, .day], from: newDate)
            }
        )
    }

    private var startTimeBinding: Binding<Date> {
        Binding(
            get: { timeDate(from: draft.startTime ?? DateComponents(hour: 9, minute: 0)) },
            set: { newDate in
                let components = calendar.dateComponents([.hour, .minute], from: newDate)
                draft.startTime = components
                draft.isAllDay = false
            }
        )
    }

    private var endTimeBinding: Binding<Date> {
        Binding(
            get: { timeDate(from: draft.endTime ?? DateComponents(hour: 10, minute: 0)) },
            set: { newDate in
                let components = calendar.dateComponents([.hour, .minute], from: newDate)
                draft.endTime = components
            }
        )
    }

    private func timeDate(from components: DateComponents) -> Date {
        let today = calendar.dateComponents([.year, .month, .day], from: .now)
        let merged = DateComponents(
            year: today.year,
            month: today.month,
            day: today.day,
            hour: components.hour ?? 9,
            minute: components.minute ?? 0
        )
        return calendar.date(from: merged) ?? .now
    }
}
