import Foundation
import Observation

@MainActor
@Observable
final class ChoreState {
    var chores: [Chore] = []
    var isLoading = false
    var errorMessage: String?

    private let service = ChoreService()
    private var householdId: UUID?
    private var latestLoadId = UUID()

    var pendingChores: [Chore] {
        chores.filter { !$0.isCompleted }
    }

    var completedChores: [Chore] {
        chores.filter { $0.isCompleted }
    }

    var overdueChores: [Chore] {
        pendingChores.filter { $0.dueDate < Date() }
    }

    func loadChores(householdId: UUID?) async {
        // Remember which request is newest so an older response is ignored.
        let loadId = UUID()
        latestLoadId = loadId
        if self.householdId != householdId {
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
            let loadedChores = try await service.getChores(householdId: householdId)
            guard latestLoadId == loadId else { return }
            chores = loadedChores
        } catch {
            guard latestLoadId == loadId else { return }
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    // Return true only after the database confirms the save.
    @discardableResult
    func addChore(_ chore: NewChore) async -> Bool {
        errorMessage = nil
        do {
            let savedChore = try await service.addChore(chore)
            guard householdId == savedChore.householdId else { return true }
            // A refresh started before this save must not replace the new list.
            latestLoadId = UUID()
            isLoading = false
            chores.removeAll { $0.id == savedChore.id }
            chores.append(savedChore)
            chores.sort { $0.dueDate < $1.dueDate }
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func updateChore(_ chore: Chore, changes: ChoreUpdate) async throws {
        let savedChore = try await service.updateChore(chore, changes: changes)
        guard householdId == savedChore.householdId else { return }
        latestLoadId = UUID()
        isLoading = false
        chores.removeAll { $0.id == savedChore.id }
        chores.append(savedChore)
        chores.sort { $0.dueDate < $1.dueDate }
        errorMessage = nil
    }

    func completeChore(_ chore: Chore) async {
        errorMessage = nil
        do {
            try await service.completeChore(choreId: chore.id)
            guard householdId == chore.householdId else { return }
            await loadChores(householdId: chore.householdId)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
