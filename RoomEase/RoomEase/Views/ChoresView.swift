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

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {

                if appState.household == nil {

                    Text("Join a household first.")

                } else if choreState.isLoading {

                    ProgressView("Loading chores...")

                } else if let error = choreState.errorMessage {

                    Text(error)
                        .foregroundStyle(.red)

                } else {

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
                            assigneeName: chore.assignedTo == appState.userId
                                ? "You" : "Roommate",
                            canComplete: chore.assignedTo == appState.userId,
                            onComplete: {
                                Task {
                                    await choreState.completeChore(chore)
                                }
                            }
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
                            assigneeName: chore.assignedTo == appState.userId
                                ? "You" : "Roommate",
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
        .task(id: appState.household?.id) {
            if let householdId = appState.household?.id {
                await choreState.loadChores(
                    householdId: householdId
                )
            }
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
