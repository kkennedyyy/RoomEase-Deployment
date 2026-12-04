import SwiftUI

// The same form is used for adding an event and editing an existing event.
struct CalendarEventForm: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    let event: CalendarEvent?
    let householdId: UUID
    let calendarState: CalendarState

    @State private var title: String
    @State private var details: String
    @State private var location: String
    @State private var startTime: Date
    @State private var endTime: Date
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var showingDeleteConfirmation = false

    init(
        event: CalendarEvent? = nil,
        householdId: UUID,
        selectedDate: Date,
        calendarState: CalendarState
    ) {
        self.event = event
        self.householdId = householdId
        self.calendarState = calendarState

        // New events start at 9 AM on the day selected in the calendar.
        let defaultStart = Calendar.current.date(
            bySettingHour: 9, minute: 0, second: 0, of: selectedDate
        ) ?? selectedDate

        _title = State(initialValue: event?.title ?? "")
        _details = State(initialValue: event?.description ?? "")
        _location = State(initialValue: event?.location ?? "")
        _startTime = State(initialValue: event?.startTime ?? defaultStart)
        _endTime = State(initialValue: event?.endTime ?? defaultStart.addingTimeInterval(3600))
    }

    private var canEdit: Bool {
        guard appState.userId != nil,
              appState.household?.id == householdId else {
            return false
        }
        if let event {
            return event.createdBy == appState.userId && event.householdId == householdId
        }
        return true
    }

    private var canSave: Bool {
        canEdit && !isSaving && endTime > startTime
            && !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Event Details") {
                    TextField("Event name", text: $title)
                    TextField("Description (optional)", text: $details, axis: .vertical)
                        .lineLimit(3...6)
                    TextField("Location (optional)", text: $location)
                }
                .disabled(!canEdit || isSaving)

                Section("Schedule") {
                    DatePicker("Starts", selection: $startTime)
                    DatePicker("Ends", selection: $endTime)

                    if endTime <= startTime {
                        Text("The end time must be after the start time.")
                            .foregroundStyle(.red)
                    }
                }
                .disabled(!canEdit || isSaving)

                if !canEdit {
                    Text("Only the creator can change this event in its household.")
                        .foregroundStyle(.secondary)
                }

                if let errorMessage {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                }

                if isSaving {
                    ProgressView("Saving changes...")
                }

                if event != nil && canEdit {
                    Section {
                        Button("Delete Event", role: .destructive) {
                            showingDeleteConfirmation = true
                        }
                        .disabled(isSaving)
                    }
                }
            }
            .navigationTitle(event == nil ? "Add Event" : "Event Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                        .disabled(isSaving)
                }
                ToolbarItem(placement: .confirmationAction) {
                    if canEdit {
                        Button("Save") {
                            Task { await save() }
                        }
                        .disabled(!canSave)
                    }
                }
            }
            .interactiveDismissDisabled(isSaving)
            .confirmationDialog(
                "Delete this event?",
                isPresented: $showingDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Delete Event", role: .destructive) {
                    Task { await deleteEvent() }
                }
                Button("Cancel", role: .cancel) {}
            }
        }
        .tint(Color.roomEasePrimary)
    }

    private func save() async {
        guard canSave else { return }
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        let savedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let savedDetails = details.trimmingCharacters(in: .whitespacesAndNewlines)
        let savedLocation = location.trimmingCharacters(in: .whitespacesAndNewlines)

        do {
            if let event {
                let changes = CalendarEventUpdate(
                    title: savedTitle,
                    description: savedDetails,
                    startTime: startTime,
                    endTime: endTime,
                    location: savedLocation
                )
                try await calendarState.updateEvent(event, changes: changes)
            } else {
                let newEvent = NewCalendarEvent(
                    householdId: householdId,
                    title: savedTitle,
                    description: savedDetails,
                    startTime: startTime,
                    endTime: endTime,
                    location: savedLocation
                )
                try await calendarState.addEvent(newEvent)
            }
            dismiss()
        } catch {
            errorMessage = "Couldn't save this event. \(error.localizedDescription)"
        }
    }

    private func deleteEvent() async {
        guard canEdit, !isSaving, let event else { return }
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        do {
            try await calendarState.deleteEvent(event)
            dismiss()
        } catch {
            errorMessage = "Couldn't delete this event. \(error.localizedDescription)"
        }
    }
}
