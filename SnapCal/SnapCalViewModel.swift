import Foundation
import SwiftUI
import UIKit

@MainActor
final class SnapCalViewModel: ObservableObject {
    enum Stage: Equatable {
        case importing
        case processing
        case review
    }

    struct AlertItem: Identifiable {
        let id = UUID()
        let title: String
        let message: String
    }

    @Published var stage: Stage = .importing
    @Published var targetPerson = ""
    @Published var selectedImage: UIImage?
    @Published var processingMessage = "Reading text..."
    @Published var drafts: [EventDraft] = []
    @Published var reviewMessage: String?
    @Published var alertItem: AlertItem?

    private let ocrService: OCRService
    private let calendarService: CalendarService

    init(
        ocrService: OCRService = OCRService(),
        calendarService: CalendarService = CalendarService()
    ) {
        self.ocrService = ocrService
        self.calendarService = calendarService
    }

    var canExtract: Bool {
        selectedImage != nil && !targetPerson.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func reset() {
        stage = .importing
        selectedImage = nil
        drafts = []
        reviewMessage = nil
        alertItem = nil
    }

    func addManualEvent() {
        stage = .review
        drafts.insert(EventDraft.blank(), at: 0)
        if reviewMessage == nil {
            reviewMessage = "Fill in the missing fields, then save to Calendar."
        }
    }

    func deleteDrafts(at offsets: IndexSet) {
        drafts.remove(atOffsets: offsets)
    }

    func extractEvents() async {
        guard canExtract, let selectedImage else {
            alertItem = AlertItem(
                title: "Missing Input",
                message: "Choose an image and enter your name before extracting events."
            )
            return
        }

        stage = .processing
        processingMessage = "Reading text..."
        reviewMessage = nil
        alertItem = nil

        let ocrText: String
        do {
            ocrText = try await ocrService.extractText(from: selectedImage)
        } catch {
            stage = .importing
            alertItem = AlertItem(title: "OCR Failed", message: error.localizedDescription)
            return
        }

        guard !ocrText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            drafts = []
            reviewMessage = "No readable text was found. Add events manually or try a clearer image."
            stage = .review
            return
        }

        processingMessage = "Extracting events..."

        do {
            let configuration = try AppConfiguration.llmConfiguration()
            let extractionService = LLMExtractionService(configuration: configuration)
            let extractedEvents = try await extractionService.extractEvents(
                from: LLMExtractionRequest(
                    targetPerson: targetPerson.trimmingCharacters(in: .whitespacesAndNewlines),
                    ocrText: ocrText
                )
            )

            drafts = extractedEvents.map(EventDraft.init(extractedEvent:))
            reviewMessage = extractedEvents.isEmpty ? "No matching events were found. Add one manually if needed." : nil
            stage = .review
        } catch {
            let fallbackEvents = RuleBasedScheduleExtractor.extractEvents(
                from: ocrText,
                targetPerson: targetPerson
            )

            drafts = fallbackEvents.map(EventDraft.init(extractedEvent:))
            if fallbackEvents.isEmpty {
                reviewMessage = "\(error.localizedDescription) You can still add events manually."
            } else {
                reviewMessage = "The network extractor was unavailable, so these are local best-effort results."
            }
            stage = .review
        }
    }

    func saveToCalendar() async {
        do {
            let summary = try await calendarService.save(events: drafts)
            alertItem = AlertItem(title: "Calendar Updated", message: summaryMessage(for: summary))
        } catch {
            alertItem = AlertItem(title: "Calendar Save Failed", message: error.localizedDescription)
        }
    }

    private func summaryMessage(for summary: SaveSummary) -> String {
        if summary.failures.isEmpty {
            return summary.savedCount == 1 ? "Saved 1 event." : "Saved \(summary.savedCount) events."
        }

        let failureSummary = summary.failures
            .map { "\($0.title): \($0.reason)" }
            .joined(separator: "\n")

        return """
        Saved \(summary.savedCount) event(s).

        \(failureSummary)
        """
    }
}
