import SwiftUI

struct CalendarView: View {
    @Environment(AppState.self) private var appState
    @State private var calendarState = CalendarState()
    @State private var selectedDate = Date()
    @State private var showingNewEvent = false
    @State private var selectedEvent: CalendarEvent?

    private var eventsForSelectedDay: [CalendarEvent] {
        calendarState.events.filter {
            $0.householdId == appState.household?.id && $0.occurs(on: selectedDate)
        }
    }

    private var choresForSelectedDay: [Chore] {
        calendarState.chores.filter {
            $0.householdId == appState.household?.id
                && Calendar.current.isDate($0.dueDate, inSameDayAs: selectedDate)
        }
    }

    var body: some View {
        List {
            if appState.household == nil {
                Text("Join a household to use the calendar.")
            } else {
                Section {
                    DatePicker("Choose a day", selection: $selectedDate, displayedComponents: .date)
                        .datePickerStyle(.graphical)
                }

                if calendarState.isLoading {
                    ProgressView("Loading calendar...")
                }

                if let error = calendarState.errorMessage {
                    Section {
                        Text(error).foregroundStyle(.red)
                        Button("Try Again") {
                            Task { await loadCalendar() }
                        }
                    }
                }

                Section("Events on \(selectedDate.formatted(date: .abbreviated, time: .omitted))") {
                    if eventsForSelectedDay.isEmpty && !calendarState.isLoading {
                        Text("No events for this day.")
                            .foregroundStyle(.secondary)
                    }

                    ForEach(eventsForSelectedDay) { event in
                        Button {
                            selectedEvent = event
                        } label: {
                            eventRow(event)
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Opens event details")
                    }
                }

                Section("Chore Deadlines") {
                    if choresForSelectedDay.isEmpty && !calendarState.isLoading {
                        Text("No chores due this day.")
                            .foregroundStyle(.secondary)
                    }

                    ForEach(choresForSelectedDay) { chore in
                        VStack(alignment: .leading, spacing: 4) {
                            Label(
                                chore.title,
                                systemImage: chore.isCompleted ? "checkmark.circle.fill" : "checklist"
                            )
                            Text("\(chore.dueDate.formatted(date: .omitted, time: .shortened)) · \(appState.name(for: chore.assignedTo))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            if chore.isCompleted {
                                Text("Completed")
                                    .font(.caption)
                                    .foregroundStyle(.green)
                            }
                        }
                    }

                    NavigationLink("Manage Chores") {
                        ChoresView()
                    }
                }
            }
        }
        .navigationTitle("Calendar")
        .tint(Color.roomEasePrimary)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showingNewEvent = true
                } label: {
                    Label("Add Event", systemImage: "plus")
                }
                .disabled(appState.household == nil || appState.userId == nil)
            }
        }
        .sheet(isPresented: $showingNewEvent) {
            if let householdId = appState.household?.id {
                CalendarEventForm(
                    householdId: householdId,
                    selectedDate: selectedDate,
                    calendarState: calendarState
                )
            }
        }
        .sheet(item: $selectedEvent) { event in
            CalendarEventForm(
                event: event,
                householdId: event.householdId,
                selectedDate: selectedDate,
                calendarState: calendarState
            )
        }
        .task(id: appState.household?.id) {
            await loadCalendar()
        }
        .refreshable {
            await loadCalendar()
        }
    }

    private func eventRow(_ event: CalendarEvent) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(event.title, systemImage: "calendar")
                .font(.headline)
            Text("\(event.startTime.formatted(date: .abbreviated, time: .shortened)) – \(event.endTime.formatted(date: .abbreviated, time: .shortened))")
                .font(.caption)
                .foregroundStyle(.secondary)
            if let location = event.location, !location.isEmpty {
                Text(location)
                    .font(.subheadline)
            }
            Text("Created by \(appState.name(for: event.createdBy))")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }

    private func loadCalendar() async {
        await calendarState.loadCalendar(householdId: appState.household?.id)
    }
}
