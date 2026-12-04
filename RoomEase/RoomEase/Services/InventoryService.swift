//
//  InventoryService.swift
//  RoomEase
//
//  Purpose:
//  Handles database operations for shared household
//  inventory using Supabase
//
//  Supports retrieving inventory, adding items,
//  updating quantities, and managing stock availability
//
//

import Foundation
import Supabase

enum InventoryService {

    // Retrieve all inventory items for a specific household
    static func fetch(
        _ householdId: UUID
    ) async throws -> [InventoryRecord] {

        try await supabase
            .from("inventory_items")
            .select()
            .eq("household_id", value: householdId.uuidString)
            .order("name")
            .execute()
            .value
    }

    // Add a new inventory item to the database
    static func add(
        _ item: NewInventory
    ) async throws {

        try await supabase
            .from("inventory_items")
            .insert(item)
            .execute()
    }

    // Update the quantity of an existing inventory item
    static func quantity(
        _ item: InventoryRecord,
        _ newQuantity: Int
    ) async throws {

        // Prevent negative inventory quantities
        guard newQuantity >= 0 else {
            throw NSError(
                domain: "InventoryService",
                code: 1,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Quantity cannot be negative."
                ]
            )
        }

        let updated: [InventoryRecord] = try await supabase
            .from("inventory_items")
            .update(["quantity": newQuantity])
            .eq("id", value: item.id.uuidString)
            .eq(
                "household_id",
                value: item.householdId.uuidString
            )
            .select()
            .execute()
            .value

        // Verify that the database record was updated
        guard !updated.isEmpty else {
            throw NSError(
                domain: "InventoryService",
                code: 2,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Unable to update inventory item."
                ]
            )
        }
    }

    // Mark an item as out of stock without deleting it
    static func markOutOfStock(
        _ item: InventoryRecord
    ) async throws {

        try await quantity(item, 0)
    }

    // Restock an item by setting its new total quantity
    static func restock(
        _ item: InventoryRecord,
        _ newQuantity: Int
    ) async throws {

        try await quantity(item, newQuantity)
    }

    // Permanently remove an inventory item
    static func delete(
        _ item: InventoryRecord
    ) async throws {

        let deleted: [InventoryRecord] = try await supabase
            .from("inventory_items")
            .delete()
            .eq("id", value: item.id.uuidString)
            .eq(
                "household_id",
                value: item.householdId.uuidString
            )
            .select()
            .execute()
            .value

        guard !deleted.isEmpty else {
            throw NSError(
                domain: "InventoryService",
                code: 3,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Unable to delete inventory item."
                ]
            )
        }
    }
}
