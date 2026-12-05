//
//  ChoreState.swift
//  RoomEase
//
//  Created by Mack, Kristen on 12/3/26.
//

import Foundation
import Observation

@MainActor
@Observable
final class ChoreState {

    var chores: [Chore] = []
    var isLoading = false
    var errorMessage: String?

    private let service = ChoreService()

    // Chores that have not been completed
    var pendingChores: [Chore] {
        chores.filter { !$0.isCompleted }
    }

    // Chores that have been completed
    var completedChores: [Chore] {
        chores.filter { $0.isCompleted }
    }

    // Pending chores past their due date
    var overdueChores: [Chore] {
        pendingChores.filter { $0.dueDate < Date() }
    }

    // Retrieve household chores
    func loadChores(householdId: UUID) async {
        isLoading = true
        errorMessage = nil

        defer {
            isLoading = false
        }

        do {
            chores = try await service.getChores(
                householdId: householdId
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // Add a new chore
    func addChore(_ chore: NewChore) async {
        errorMessage = nil

        do {
            try await service.addChore(chore)

            await loadChores(
                householdId: chore.householdId
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // Complete a chore
    func completeChore(_ chore: Chore) async {
        errorMessage = nil

        do {
            try await service.completeChore(
                choreId: chore.id
            )

            await loadChores(
                householdId: chore.householdId
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
