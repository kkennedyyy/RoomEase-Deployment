//
//  ChoreModels.swift
//  RoomEase
//
//  Created by Mack, Kristen on 12/3/26.
//

import Foundation

nonisolated struct Chore: Codable, Identifiable {
    let id: UUID
    let householdId: UUID
    var title: String
    var description: String?
    var assignedTo: UUID
    let createdBy: UUID
    var dueDate: Date
    var status: String
    var completedAt: Date?
    let createdAt: Date

    var isCompleted: Bool {
        status == "completed"
    }

    func canEdit(userId: UUID?) -> Bool {
        status == "pending" && createdBy == userId
    }

    enum CodingKeys: String, CodingKey {
        case id, title, description, status
        case householdId = "household_id"
        case assignedTo = "assigned_to"
        case createdBy = "created_by"
        case dueDate = "due_date"
        case completedAt = "completed_at"
        case createdAt = "created_at"
    }
}

nonisolated struct NewChore: Encodable {
    let householdId: UUID
    let title: String
    let description: String?
    let assignedTo: UUID
    let dueDate: Date

    enum CodingKeys: String, CodingKey {
        case title, description
        case householdId = "household_id"
        case assignedTo = "assigned_to"
        case dueDate = "due_date"
    }
}

// Only the fields the creator may edit. Identity and completion stay unchanged.
nonisolated struct ChoreUpdate: Encodable {
    let title: String
    let description: String?
    let assignedTo: UUID
    let dueDate: Date

    enum CodingKeys: String, CodingKey {
        case title, description
        case assignedTo = "assigned_to"
        case dueDate = "due_date"
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(title, forKey: .title)
        // Send null when cleared; omitting this key would keep the old description.
        if let description {
            try container.encode(description, forKey: .description)
        } else {
            try container.encodeNil(forKey: .description)
        }
        try container.encode(assignedTo, forKey: .assignedTo)
        try container.encode(dueDate, forKey: .dueDate)
    }
}
