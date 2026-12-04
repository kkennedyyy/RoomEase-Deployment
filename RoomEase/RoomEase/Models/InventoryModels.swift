//
//  InventoryModels.swift
//  RoomEase
//
//  Purpose:
//  Defines the inventory data exchanged between
//  RoomEase and the Supabase database
//
//

import Foundation

// Represents an existing inventory item in Supabase
nonisolated struct InventoryRecord: Codable, Identifiable {
    let id: UUID
    let householdId: UUID
    let name: String
    let category: String
    let quantity: Int
    let unit: String
    let minimumQuantity: Int

    // Determine stock status based on quantity
    var stockStatus: String {
        if quantity == 0 {
            return "Out of stock"
        } else if quantity <= minimumQuantity {
            return "Low stock"
        } else {
            return "In stock"
        }
    }

    enum CodingKeys: String, CodingKey {
        case id
        case householdId = "household_id"
        case name
        case category
        case quantity
        case unit
        case minimumQuantity = "minimum_quantity"
    }
}

// Represents a new item being inserted into Supabase
nonisolated struct NewInventory: Encodable {
    let householdId: UUID
    let name: String
    let category: String
    let quantity: Int
    let unit: String
    let minimumQuantity: Int

    enum CodingKeys: String, CodingKey {
        case householdId = "household_id"
        case name
        case category
        case quantity
        case unit
        case minimumQuantity = "minimum_quantity"
    }
}
