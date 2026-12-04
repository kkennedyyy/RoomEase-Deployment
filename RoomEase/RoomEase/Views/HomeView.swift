//
//  HomeView.swift
//  RoomEase
//
//  Purpose:
//  Displays the household dashboard, assigned chores,
//  chore creation, and household harmony scores
//
//  Preserves Lauren's original welcome content and
//  integrates chore models, service,
//  state management, and reusable chore row
//
//

import SwiftUI
import Charts

struct HomeView: View {

    @Environment(AppState.self) private var appState

    // Use chore state management
    @State private var choreState = ChoreState()
    @State private var editingChore: Chore?

    // Chore creation form
    @State private var choreTitle = ""
    @State private var choreDescription = ""
    @State private var assignedTo: UUID?
    @State private var dueDate = Date().addingTimeInterval(3600)

    // Track database operations
    @State private var busy = false

    // Controls keyboard visibility
    @FocusState private var isChoreFieldFocused: Bool

    // Chores assigned to the signed-in user
    private var myChores: [Chore] {
        choreState.chores.filter {
            $0.assignedTo == appState.userId
        }
    }

    // Pending chores assigned to the signed-in user
    private var myPendingChores: [Chore] {
        myChores.filter {
            !$0.isCompleted
        }
    }

    // Calculate the user's score from completed chores
    private var myScore: Int {
        myChores.filter {
            $0.isCompleted
        }.count * 10
    }

    var body: some View {
        List {

            // Original RoomEase welcome content
            Section {
                VStack(spacing: 10) {

                    Image(systemName: "house.fill")
                        .font(.system(size: 40))
                        .foregroundStyle(Color.roomEasePrimary)

                    Text("Welcome to RoomEase!")
                        .font(.title2)
                        .fontWeight(.bold)

                    Text(
                        "Making shared living easier, one task at a time."
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                    Text(appState.household?.name ?? "Household")
                        .font(.headline)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical)
            }

            // Personal dashboard
            Section("My Overview") {

                LabeledContent(
                    "My Harmony Score",
                    value: "\(myScore) points"
                )

                LabeledContent(
                    "Pending Chores",
                    value: "\(myPendingChores.count)"
                )

                LabeledContent(
                    "Completed Chores",
                    value: "\(myChores.filter { $0.isCompleted }.count)"
                )
            }

            // Display chores assigned to the current user
            Section("My Assigned Chores") {

                if choreState.isLoading && myChores.isEmpty {
                    ProgressView("Loading chores...")
                } else if myPendingChores.isEmpty {
                    Text("No pending chores assigned to you.")
                        .foregroundStyle(.secondary)
                }

                ForEach(myPendingChores) { chore in

                    // Reuse Kristen's chore row
                    ChoreRowView(
                        chore: chore,
                        assigneeName: "You",
                        canComplete: !busy,
                        onComplete: {
                            Task {
                                await completeChore(chore)
                            }
                        },
                        onEdit: chore.canEdit(userId: appState.userId) && !busy
                            ? { editingChore = chore } : nil
                    )
                }
            }

            // Create and assign a new household chore
            Section("Add a Chore") {

                TextField("Chore name", text: $choreTitle)
                    .focused($isChoreFieldFocused)

                TextField(
                    "Description (optional)",
                    text: $choreDescription
                )
                .focused($isChoreFieldFocused)

                Picker("Assign to", selection: $assignedTo) {

                    Text("Select roommate")
                        .tag(nil as UUID?)

                    ForEach(appState.members) { member in

                        Text(appState.name(for: member.id))
                            .tag(Optional(member.id))
                    }
                }

                DatePicker(
                    "Due date",
                    selection: $dueDate,
                    displayedComponents: [.date, .hourAndMinute]
                )

                Button("Add Chore") {
                    Task {
                        await addChore()
                    }
                }
                .disabled(
                    busy ||
                    choreTitle.trimmingCharacters(
                        in: .whitespacesAndNewlines
                    ).isEmpty ||
                    assignedTo == nil
                )
            }

            // Household chore summary
            Section("Household Chores") {

                LabeledContent(
                    "Pending",
                    value: "\(choreState.pendingChores.count)"
                )

                LabeledContent(
                    "Completed",
                    value: "\(choreState.completedChores.count)"
                )

                LabeledContent(
                    "Overdue",
                    value: "\(choreState.overdueChores.count)"
                )

                // Navigate to Kristen's full chore screen.
                NavigationLink {
                    ChoresView()
                } label: {
                    Label(
                        "View All Household Chores",
                        systemImage: "checklist"
                    )
                }
            }

            // Display roommate scores using Swift Charts
            Section("Household Harmony") {

                if appState.members.isEmpty {
                    Text("No household members found.")
                        .foregroundStyle(.secondary)
                } else {
                    Chart {
                        ForEach(appState.members) { member in

                            BarMark(
                                x: .value(
                                    "Roommate",
                                    appState.name(for: member.id)
                                ),
                                y: .value(
                                    "Points",
                                    score(for: member.id)
                                )
                            )
                            .foregroundStyle(Color.roomEasePrimary)
                        }
                    }
                    .frame(height: 180)

                    Text("Earn 10 points for each completed chore.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            // Display database errors
            if let error = choreState.errorMessage {
                Text(error)
                    .foregroundStyle(.red)
            }

            if busy {
                ProgressView()
            }
        }
        .sheet(item: $editingChore) { chore in
            ChoreEditorView(
                chore: chore,
                householdId: chore.householdId,
                choreState: choreState
            )
        }
        .navigationTitle("RoomEase")
        .tint(Color.roomEasePrimary)
        .scrollDismissesKeyboard(.interactively)

        .toolbar {
            ProfileButton()
        }

        // Load chores when the household changes
        .task(id: appState.household?.id) {
            assignedTo = appState.userId
            await loadChores()
        }

        // Refresh when returning from ChoresView
        .onAppear {
            Task {
                await loadChores()
            }
        }

        // Retrieve updated household data
        .refreshable {
            await appState.reload()
            await loadChores()
        }
    }

    // Retrieve chores using Kristen's ChoreState
    private func loadChores() async {

        await choreState.loadChores(householdId: appState.household?.id)
    }

    // Calculate a roommate's completed chore score
    private func score(for userId: UUID) -> Int {

        choreState.completedChores.filter {
            $0.assignedTo == userId
        }.count * 10
    }

    // Create a chore using Kristen's models and state
    private func addChore() async {

        guard !busy,
              let householdId = appState.household?.id,
              let assignedTo,
              appState.members.contains(where: {
                  $0.id == assignedTo
              })
        else {
            return
        }

        let title = choreTitle.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        let description = choreDescription.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !title.isEmpty else {
            return
        }

        busy = true

        defer {
            busy = false
        }

        let newChore = NewChore(
            householdId: householdId,
            title: title,
            description: description.isEmpty ? nil : description,
            assignedTo: assignedTo,
            dueDate: dueDate
        )

        // Clear the form only after the database confirms the save.
        let wasSaved = await choreState.addChore(newChore)
        if wasSaved {

            choreTitle = ""
            choreDescription = ""
            self.assignedTo = appState.userId
            dueDate = Date().addingTimeInterval(3600)

            // Dismiss the keyboard
            isChoreFieldFocused = false
        }
    }

    // Complete a chore assigned to the current user
    private func completeChore(_ chore: Chore) async {

        guard !busy,
              !chore.isCompleted,
              chore.assignedTo == appState.userId
        else {
            return
        }

        busy = true

        defer {
            busy = false
        }

        // Uses Kristen's service and Supabase RPC.
        await choreState.completeChore(chore)
    }
}
