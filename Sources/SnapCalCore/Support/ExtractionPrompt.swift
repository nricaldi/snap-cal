import Foundation

public struct LLMExtractionRequest: Hashable, Sendable {
    public var targetPerson: String
    public var ocrText: String

    public init(targetPerson: String, ocrText: String) {
        self.targetPerson = targetPerson
        self.ocrText = ocrText
    }
}

enum ExtractionPrompt {
    static let system = """
    You extract calendar events from OCR text taken from schedules, calendars, flyers, or similar images.

    The schedule may include multiple people. Your job is to extract only the events that are most likely relevant to the target person.

    OUTPUT:
    Return a JSON array of event objects.

    Return JSON only.
    Do not include markdown.
    Do not include explanations.
    Do not wrap the JSON in code fences.

    FORMAT:
    [
      {
        "title": "string",
        "date": "YYYY-MM-DD or null",
        "start_time": "HH:MM or null",
        "end_time": "HH:MM or null",
        "is_all_day": false,
        "location": "string or null",
        "notes": "string or null"
      }
    ]

    RULES:
    1. Only return events that are likely associated with the TARGET_PERSON.
    2. An event is considered relevant if:
       - The TARGET_PERSON's name appears in the same line
       - The text includes "me" (assume it refers to TARGET_PERSON)
       - The structure strongly suggests assignment to that person
    3. If unsure whether an event belongs to the TARGET_PERSON, prefer INCLUDING it.
    4. Do NOT include events clearly belonging only to other people.
    5. Extract date context:
       - The text may include a month and year (e.g. "March 2026")
       - Combine this with day numbers to form full dates
       - Format as YYYY-MM-DD
    6. Extract times:
       - Normalize to 24-hour format HH:MM
       - Example: "7:30AM" -> "07:30", "3PM" -> "15:00"
    7. If only one time is present:
       - Use it as start_time
       - end_time = null
    8. If no time is present but a date is clear:
       - start_time = null
       - end_time = null
       - is_all_day = true
    9. Title:
       - Use a simple title like "Work" unless a better one is clearly present
    10. Notes:
        - Include the original line of text if it helps preserve context
    11. Do NOT hallucinate:
        - If a field is unclear, use null
    12. The OCR text may be noisy, duplicated, or out of order:
        - Deduplicate events when possible
        - Be robust to formatting issues
    13. If no relevant events are found:
        - return []
    """

    static func userMessage(for request: LLMExtractionRequest) -> String {
        """
        TARGET_PERSON: "\(request.targetPerson)"

        OCR_TEXT:
        \(request.ocrText)
        """
    }
}
