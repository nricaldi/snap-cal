# SnapCal – MVP PRD

## 1. Overview
SnapCal is a lightweight iOS app that converts images containing event information (flyers, schedules, screenshots) into structured calendar events.

Users can scan or upload an image, review detected events, make edits, and save them directly to their calendar.

---

## 2. Goal
Enable a user to go from **image → calendar events in under 30 seconds**.

---

## 3. Core User Flow

1. User opens app  
2. User selects:
   - Take photo  
   - Upload image  
3. App extracts text from image (OCR)  
4. App sends text to SnapCal backend API → returns structured events  
5. User sees review screen with detected events  
6. User can:
   - Edit event  
   - Delete event  
   - Add new event  
7. User taps “Add to Calendar”  
8. Events are saved to iOS Calendar  

---

## 4. Core Features (MVP)

### Image Input
- Camera capture  
- Photo library upload  

### Text Extraction
- OCR using Apple Vision framework  

### Event Parsing (Backend API)
- Input: raw OCR text  
- Output: structured JSON array:

```json
[
  {
    "title": "Event name",
    "date": "YYYY-MM-DD",
    "start_time": "HH:MM",
    "end_time": "HH:MM",
    "location": "Optional",
    "notes": "Optional"
  }
]
```

### Review & Edit Screen
- List of detected events  
- Editable fields:
  - Title  
  - Date  
  - Start time  
  - End time  
  - Location  

- Actions:
  - Delete event  
  - Add new event  

### Calendar Integration
- Save events using iOS EventKit  
- Request calendar permissions  

---

## 5. Non-Goals (MVP Constraints)
- No user accounts  
- No backend or database  
- No event syncing or persistence  
- No multi-calendar selection UI  
- No Google Calendar API integration  
- No recurring events  
- No timezone handling beyond device default  

---

## 6. UX Principles
- Fast over perfect accuracy  
- Always allow user correction  
- Minimal steps and friction  
- Clean, native iOS feel  

---

## 7. Edge Cases (Must Handle)
- OCR returns messy or incomplete text  
- Backend returns:
  - No events  
  - Invalid or malformed JSON  

- Missing fields (date, time, etc.)  
- Duplicate events  
- User denies calendar permissions  

### Expected Behavior
- Show clear fallback states  
- Allow manual event creation if parsing fails  

---

## 8. Success Criteria
- User can successfully create at least one event from an image  
- End-to-end flow takes less than 30 seconds  
- Parsing is “good enough” with edit step  

---

## 9. Future Enhancements (Not in MVP)
- Google Calendar API integration  
- Event confidence scoring  
- Duplicate detection  
- Batch image processing  
- Event sharing/export  
- More advanced parsing (multi-day, recurring events, etc.)  

---

## 10. Technical Notes
- OCR: Apple Vision framework  
- Calendar: EventKit  
- Event parsing: SnapCal backend API  
- Platform: Swift + SwiftUI  
- Architecture: Fully client-side  
