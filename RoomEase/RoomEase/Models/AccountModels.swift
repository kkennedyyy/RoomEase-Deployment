//
//  AccountModels.swift
//  RoomEase
//
//  Swift versions of the account tables in supabase:
//  profiles, households, and household_members
//
//  Created by Odom, Brice on 12/2/26.
//

import Foundation

// RoomEase user. created automatically by trigger on sign up
nonisolated struct Profile: Codable, Identifiable, Hashable {
    let id: UUID
    var fullName: String
    var avatarUrl: String?

    enum CodingKeys: String, CodingKey {
        case id
        case fullName = "full_name"
        case avatarUrl = "avatar_url"
    }
}

// shared household, can be joined with invite code
nonisolated struct Household: Codable, Identifiable {
    let id: UUID
    var name: String
    var description: String?
    var inviteCode: String

    enum CodingKeys: String, CodingKey {
        case id, name, description
        case inviteCode = "invite_code"
    }
}

// links a user to a household
// ^roles: owner or member
nonisolated struct Membership: Codable {
    let householdId: UUID
    let userId: UUID
    let role: String

    enum CodingKeys: String, CodingKey {
        case role
        case householdId = "household_id"
        case userId = "user_id"
    }
}
