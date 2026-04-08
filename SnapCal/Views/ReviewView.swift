import SwiftUI

struct ReviewView: View {
    @ObservedObject var viewModel: SnapCalViewModel

    var body: some View {
        List {
            if let reviewMessage = viewModel.reviewMessage {
                Section {
                    Text(reviewMessage)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            if viewModel.drafts.isEmpty {
                Section {
                    ContentUnavailableView(
                        "No Events Yet",
                        systemImage: "calendar",
                        description: Text("Add an event manually or try a different image.")
                    )
                    .frame(maxWidth: .infinity)
                }
            } else {
                Section("Detected Events") {
                    ForEach($viewModel.drafts) { $draft in
                        NavigationLink {
                            EventEditorView(draft: $draft)
                        } label: {
                            EventRow(draft: draft)
                        }
                    }
                    .onDelete(perform: viewModel.deleteDrafts)
                }
            }
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 12) {
                Button {
                    Task {
                        await viewModel.saveToCalendar()
                    }
                } label: {
                    Text("Add to Calendar")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                Button("Add Event") {
                    viewModel.addManualEvent()
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
            }
            .padding(20)
            .background(.thinMaterial)
        }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Start Over") {
                    viewModel.reset()
                }
            }
        }
    }
}

private struct EventRow: View {
    let draft: EventDraft

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(draft.title)
                .font(.headline)

            Text(summaryText)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            if draft.validationState != .valid {
                Text(validationText)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
        .padding(.vertical, 4)
    }

    private var summaryText: String {
        var pieces: [String] = []

        if let date = draft.date,
           let resolvedDate = Calendar.current.date(from: date) {
            pieces.append(resolvedDate.formatted(date: .abbreviated, time: .omitted))
        } else {
            pieces.append("Date needed")
        }

        if draft.isAllDay {
            pieces.append("All-day")
        } else if let startTime = draft.startTime {
            let startText = formattedTime(startTime)
            if let endTime = draft.endTime {
                pieces.append("\(startText)-\(formattedTime(endTime))")
            } else {
                pieces.append(startText)
            }
        }

        if !draft.location.isEmpty {
            pieces.append(draft.location)
        }

        return pieces.joined(separator: " • ")
    }

    private var validationText: String {
        switch draft.validationState {
        case .valid:
            return ""
        case .missingDate:
            return "Add a date before saving."
        case .missingStartTime:
            return "Add a start time or mark all-day."
        case .invalidTimeRange:
            return "Fix the time range."
        }
    }

    private func formattedTime(_ components: DateComponents) -> String {
        let baseDate = Calendar.current.date(from: DateComponents(
            year: 2001,
            month: 1,
            day: 1,
            hour: components.hour ?? 0,
            minute: components.minute ?? 0
        )) ?? .now
        return baseDate.formatted(date: .omitted, time: .shortened)
    }
}
