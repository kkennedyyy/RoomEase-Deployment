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
    func addChore(_ chore: NewChore) async throws {
        try await supabase
            .from("chores")
            .insert(chore)
            .execute()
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
