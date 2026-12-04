import Foundation
import Supabase

// This file sends calendar requests to the database.
struct CalendarService {
    func getEvents(householdId: UUID) async throws -> [CalendarEvent] {
        try await supabase
            .from("calendar_events")
            .select()
            .eq("household_id", value: householdId.uuidString)
            .order("start_time")
            .execute()
            .value
    }

    func addEvent(_ event: NewCalendarEvent) async throws -> CalendarEvent {
        try await supabase
            .from("calendar_events")
            .insert(event)
            .select()
            .single()
            .execute()
            .value
    }

    func updateEvent(
        _ event: CalendarEvent,
        changes: CalendarEventUpdate
    ) async throws -> CalendarEvent {
        let savedEvents: [CalendarEvent] = try await supabase
            .from("calendar_events")
            .update(changes)
            .eq("id", value: event.id.uuidString)
            .eq("household_id", value: event.householdId.uuidString)
            .select()
            .execute()
            .value

        // An empty result means the event was deleted or editing was denied.
        guard let savedEvent = savedEvents.first else {
            throw NSError(
                domain: "CalendarService",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey:
                    "This event is no longer available to edit. Refresh the calendar and try again."]
            )
        }
        return savedEvent
    }

    func deleteEvent(_ event: CalendarEvent) async throws {
        let deletedEvents: [CalendarEvent] = try await supabase
            .from("calendar_events")
            .delete()
            .eq("id", value: event.id.uuidString)
            .eq("household_id", value: event.householdId.uuidString)
            .select()
            .execute()
            .value

        guard !deletedEvents.isEmpty else {
            throw NSError(
                domain: "CalendarService",
                code: 2,
                userInfo: [NSLocalizedDescriptionKey:
                    "This event could not be deleted. Refresh the calendar and try again."]
            )
        }
    }
}
