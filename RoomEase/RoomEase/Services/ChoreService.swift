//
//  ChoreService.swift
//  RoomEase
//
//  Created by Mack, Kristen on 12/3/26.
//

import Foundation
import Supabase

struct ChoreService {

    // Retrieve all chores belonging to a household
    func getChores(householdId: UUID) async throws -> [Chore] {
        try await supabase
            .from("chores")
            .select()
            .eq("household_id", value: householdId.uuidString)
            .order("due_date")
            .execute()
            .value
    }

    // Create a new chore
    func addChore(_ chore: NewChore) async throws -> Chore {
        try await supabase
            .from("chores")
            .insert(chore)
            .select()
            .single()
            .execute()
            .value
    }

    // RLS enforces creator-only editing; the pending filter also handles
    // a chore being completed on another device while the form is open.
    func updateChore(_ chore: Chore, changes: ChoreUpdate) async throws -> Chore {
        let updated: [Chore] = try await supabase
            .from("chores")
            .update(changes)
            .eq("id", value: chore.id.uuidString)
            .eq("household_id", value: chore.householdId.uuidString)
            .eq("status", value: "pending")
            .select()
            .execute()
            .value

        guard let saved = updated.first else {
            throw NSError(
                domain: "ChoreService",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey:
                    "This chore could not be edited. It may have been completed or deleted, or you may no longer have permission. Refresh the chores and try again."]
            )
        }
        return saved
    }

    // Mark a chore as completed
    func completeChore(choreId: UUID) async throws {
        try await supabase
            .rpc(
                "complete_chore",
                params: ["p_chore_id": choreId.uuidString]
            )
            .execute()
    }
}
