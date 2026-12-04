import Foundation
import Observation

// Stores the events and chore deadlines shown on the Calendar screen.
@MainActor
@Observable
final class CalendarState {
    var events: [CalendarEvent] = []
    var chores: [Chore] = []
    var isLoading = false
    var errorMessage: String?

    private let service = CalendarService()
    private let choreService = ChoreService()
    private var householdId: UUID?
    private var latestLoadId = UUID()

    func loadCalendar(householdId: UUID?) async {
        // A new request replaces older requests, such as after signing out.
        let loadId = UUID()
        latestLoadId = loadId
        if self.householdId != householdId {
            events = []
            chores = []
        }
        self.householdId = householdId
        errorMessage = nil

        guard let householdId else {
            isLoading = false
            return
        }

        isLoading = true
        do {
            let loadedEvents = try await service.getEvents(householdId: householdId)
            // Do not show an old household's response after the user switches.
            guard latestLoadId == loadId else { return }
            events = loadedEvents
        } catch {
            guard latestLoadId == loadId else { return }
            errorMessage = "Couldn't load events. \(error.localizedDescription)"
        }

        // Still try chore deadlines if loading events failed.
        do {
            let loadedChores = try await choreService.getChores(householdId: householdId)
            guard latestLoadId == loadId else { return }
            chores = loadedChores
        } catch {
            guard latestLoadId == loadId else { return }
            let message = "Couldn't load chore deadlines. \(error.localizedDescription)"
            if let previousError = errorMessage {
                errorMessage = previousError + "\n" + message
            } else {
                errorMessage = message
            }
        }
        isLoading = false
    }

    func addEvent(_ event: NewCalendarEvent) async throws {
        let savedEvent = try await service.addEvent(event)
        guard householdId == savedEvent.householdId else { return }
        // Ignore refreshes that started before this save.
        latestLoadId = UUID()
        isLoading = false
        events.removeAll { $0.id == savedEvent.id }
        events.append(savedEvent)
        events.sort { $0.startTime < $1.startTime }
    }

    func updateEvent(
        _ event: CalendarEvent,
        changes: CalendarEventUpdate
    ) async throws {
        let savedEvent = try await service.updateEvent(event, changes: changes)
        guard householdId == savedEvent.householdId else { return }
        latestLoadId = UUID()
        isLoading = false
        events.removeAll { $0.id == savedEvent.id }
        events.append(savedEvent)
        events.sort { $0.startTime < $1.startTime }
    }

    func deleteEvent(_ event: CalendarEvent) async throws {
        try await service.deleteEvent(event)
        guard householdId == event.householdId else { return }
        latestLoadId = UUID()
        isLoading = false
        events.removeAll { $0.id == event.id }
    }
}
