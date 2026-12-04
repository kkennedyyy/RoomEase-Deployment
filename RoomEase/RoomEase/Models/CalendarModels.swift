import Foundation

// One event saved in the household calendar.
nonisolated struct CalendarEvent: Codable, Identifiable {
    let id: UUID
    let householdId: UUID
    var title: String
    var description: String?
    var startTime: Date
    var endTime: Date
    var location: String?
    let createdBy: UUID
    let createdAt: Date

    // These names connect Swift properties to the database column names.
    enum CodingKeys: String, CodingKey {
        case id, title, description, location
        case householdId = "household_id"
        case startTime = "start_time"
        case endTime = "end_time"
        case createdBy = "created_by"
        case createdAt = "created_at"
    }

    // Include events that continue into this day from a previous day.
    func occurs(on day: Date, calendar: Calendar = .current) -> Bool {
        guard let dayRange = calendar.dateInterval(of: .day, for: day) else {
            return false
        }
        return startTime < dayRange.end && endTime > dayRange.start
    }
}

// Information needed to create an event.
// The database fills in its ID, creator, and creation time.
nonisolated struct NewCalendarEvent: Encodable {
    let householdId: UUID
    let title: String
    let description: String
    let startTime: Date
    let endTime: Date
    let location: String

    enum CodingKeys: String, CodingKey {
        case title, description, location
        case householdId = "household_id"
        case startTime = "start_time"
        case endTime = "end_time"
    }
}

// Only these fields can be changed after an event is created.
nonisolated struct CalendarEventUpdate: Encodable {
    let title: String
    let description: String
    let startTime: Date
    let endTime: Date
    let location: String

    enum CodingKeys: String, CodingKey {
        case title, description, location
        case startTime = "start_time"
        case endTime = "end_time"
    }
}
