import SwiftUI

// Use this form to create a chore or change an existing chore.
struct ChoreEditorView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    let chore: Chore?
    let householdId: UUID
    let choreState: ChoreState

    @State private var title: String
    @State private var details: String
    @State private var assignedTo: UUID?
    @State private var dueDate: Date
    @State private var isSaving = false
    @State private var errorMessage: String?

    init(chore: Chore? = nil, householdId: UUID, choreState: ChoreState) {
        self.chore = chore
        self.householdId = householdId
        self.choreState = choreState

        // Editing starts with the saved values. Creating starts with an empty form.
        _title = State(initialValue: chore?.title ?? "")
        _details = State(initialValue: chore?.description ?? "")
        _assignedTo = State(initialValue: chore?.assignedTo)
        _dueDate = State(initialValue: chore?.dueDate ?? Date().addingTimeInterval(3600))
    }

    private var canEdit: Bool {
        guard appState.userId != nil,
              appState.household?.id == householdId else {
            return false
        }
        if let chore {
            return chore.canEdit(userId: appState.userId) && chore.householdId == householdId
        }
        return true
    }

    private var assigneeIsMember: Bool {
        appState.members.contains { $0.id == assignedTo }
    }

    private var canSave: Bool {
        canEdit && !isSaving && assigneeIsMember
            && !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Chore Details") {
                    TextField("Chore name", text: $title)
                    TextField("Description (optional)", text: $details, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section("Assignment and Schedule") {
                    Picker("Assign to", selection: $assignedTo) {
                        Text("Select roommate").tag(nil as UUID?)
                        if let assignedTo, !assigneeIsMember {
                            Text("Roommate unavailable").tag(Optional(assignedTo))
                        }
                        ForEach(appState.members) { member in
                            Text(appState.name(for: member.id)).tag(Optional(member.id))
                        }
                    }
                    DatePicker(
                        "Due date",
                        selection: $dueDate,
                        displayedComponents: [.date, .hourAndMinute]
                    )
                }

                if !canEdit {
                    Text("Only the creator can edit a pending chore in the current household.")
                        .foregroundStyle(.red)
                } else if !assigneeIsMember {
                    Text("Choose a current household member before saving.")
                        .foregroundStyle(.red)
                }

                if let errorMessage {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                }

                if isSaving {
                    ProgressView("Saving chore...")
                }
            }
            .disabled(isSaving || !canEdit)
            .navigationTitle(chore == nil ? "Add Chore" : "Edit Chore")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .disabled(isSaving)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task { await save() }
                    }
                    .disabled(!canSave)
                }
            }
            .interactiveDismissDisabled(isSaving)
        }
        .tint(Color.roomEasePrimary)
        .onAppear {
            if chore == nil && assignedTo == nil {
                assignedTo = appState.userId
            }
        }
    }

    private func save() async {
        guard canSave, let assignedTo else { return }
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        let savedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let savedDetails = details.trimmingCharacters(in: .whitespacesAndNewlines)
        let description = savedDetails.isEmpty ? nil : savedDetails

        if let chore {
            let changes = ChoreUpdate(
                title: savedTitle,
                description: description,
                assignedTo: assignedTo,
                dueDate: dueDate
            )
            do {
                try await choreState.updateChore(chore, changes: changes)
                dismiss()
            } catch {
                errorMessage = "Couldn't save your changes. \(error.localizedDescription)"
            }
        } else {
            let newChore = NewChore(
                householdId: householdId,
                title: savedTitle,
                description: description,
                assignedTo: assignedTo,
                dueDate: dueDate
            )
            let wasSaved = await choreState.addChore(newChore)
            if wasSaved {
                dismiss()
            } else {
                errorMessage = choreState.errorMessage ?? "Couldn't save this chore."
            }
        }
    }
}
