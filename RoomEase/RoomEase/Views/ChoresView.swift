//
//  ChoresView.swift
//  RoomEase
//
//  Created by Mack, Kristen on 12/3/26.
//

import SwiftUI

struct ChoresView: View {

    @Environment(AppState.self) private var appState
    @State private var choreState = ChoreState()
    @State private var editingChore: Chore?
    @State private var showingNewChore = false
    @State private var isCompleting = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {

                if appState.household == nil {

                    Text("Join a household first.")

                } else if choreState.isLoading {

                    ProgressView("Loading chores...")

                } else {
                    if let error = choreState.errorMessage {
                        Text(error)
                            .foregroundStyle(.red)
                        Button("Try Again") {
                            Task {
                                await choreState.loadChores(householdId: appState.household?.id)
                            }
                        }
                    }

                    // Pending chores
                    Text("Pending Chores")
                        .font(.headline)

                    if choreState.pendingChores.isEmpty {
                        Text("No pending chores")
                            .foregroundStyle(.secondary)
                    }

                    ForEach(choreState.pendingChores) { chore in

                        ChoreRowView(
                            chore: chore,
                            assigneeName: appState.name(for: chore.assignedTo),
                            canComplete: chore.assignedTo == appState.userId && !isCompleting,
                            onComplete: {
                                Task {
                                    guard !isCompleting else { return }
                                    isCompleting = true
                                    defer { isCompleting = false }
                                    await choreState.completeChore(chore)
                                }
                            },
                            onEdit: chore.canEdit(userId: appState.userId) && !isCompleting
                                ? { editingChore = chore } : nil
                        )
                    }

                    // Completed chores
                    Text("Completed Chores")
                        .font(.headline)
                        .padding(.top, 8)

                    if choreState.completedChores.isEmpty {
                        Text("No completed chores")
                            .foregroundStyle(.secondary)
                    }

                    ForEach(choreState.completedChores) { chore in

                        ChoreRowView(
                            chore: chore,
                            assigneeName: appState.name(for: chore.assignedTo),
                            canComplete: false,
                            onComplete: {}
                        )
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Chores")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showingNewChore = true
                } label: {
                    Label("Add Chore", systemImage: "plus")
                }
                .disabled(appState.household == nil || isCompleting)
            }
        }
        .sheet(isPresented: $showingNewChore) {
            if let householdId = appState.household?.id {
                ChoreEditorView(householdId: householdId, choreState: choreState)
            }
        }
        .sheet(item: $editingChore) { chore in
            ChoreEditorView(
                chore: chore,
                householdId: chore.householdId,
                choreState: choreState
            )
        }
        .task(id: appState.household?.id) {
            await choreState.loadChores(householdId: appState.household?.id)
        }
        .refreshable {
            if let householdId = appState.household?.id {
                await choreState.loadChores(
                    householdId: householdId
                )
            }
        }
    }
}
