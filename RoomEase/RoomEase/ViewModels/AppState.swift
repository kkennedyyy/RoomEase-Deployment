//
//  AppState.swift
//  RoomEase
//
//  Shared state for the whole app: who is signed in,
//  ^their profile, household, and roommates.
//  Read through @Environment(AppState.self)
//
//  Created by Odom, Brice on 12/2/26.
//

import Foundation
import Observation
import Supabase

@Observable
final class AppState {
    /// True until the saved session has been checked at launch.
    var isLoading = true

    /// The signed-in user's id and email, or nil when signed out.
    var userId: UUID?
    var email: String?

    /// The signed-in user's profile.
    var profile: Profile?

    /// The user's household, or nil if they haven't created or joined one.
    var household: Household?

    /// The user's role in the household: "owner" or "member".
    var role: String?

    /// Everyone in the household, including the current user.
    var members: [Profile] = []

    var errorMessage: String?

    /// Listens for sign-in and sign-out for as long as the app runs.
    /// Supabase saves the session on the device, so users stay signed
    /// in between launches until they sign out.
    func start() async {
        for await (_, session) in supabase.auth.authStateChanges {
            userId = session?.user.id
            email = session?.user.email
            await reload()
            isLoading = false
        }
    }

    /// Reloads the profile, household, and roommates.
    func reload() async {
        await loadProfile()
        await loadHousehold()
    }

    /// Loads the signed-in user's profile.
    func loadProfile() async {
        guard let userId else {
            profile = nil
            return
        }
        do {
            let rows: [Profile] = try await supabase
                .from("profiles")
                .select()
                .eq("id", value: userId.uuidString)
                .execute()
                .value
            profile = rows.first
            errorMessage = nil
        } catch {
            errorMessage = "Couldn't load your profile. \(error.localizedDescription)"
        }
    }

    /// Loads the user's household and the profiles of everyone in it.
    /// If the user belongs to more than one, the first one they joined is used.
    func loadHousehold() async {
        guard let userId else {
            household = nil
            role = nil
            members = []
            return
        }
        do {
            let myMemberships: [Membership] = try await supabase
                .from("household_members")
                .select()
                .eq("user_id", value: userId.uuidString)
                .order("joined_at")
                .execute()
                .value

            guard let membership = myMemberships.first else {
                household = nil
                role = nil
                members = []
                return
            }
            role = membership.role

            let households: [Household] = try await supabase
                .from("households")
                .select()
                .eq("id", value: membership.householdId.uuidString)
                .execute()
                .value
            household = households.first

            let allMemberships: [Membership] = try await supabase
                .from("household_members")
                .select()
                .eq("household_id", value: membership.householdId.uuidString)
                .execute()
                .value

            members = try await supabase
                .from("profiles")
                .select()
                .in("id", values: allMemberships.map { $0.userId.uuidString })
                .order("full_name")
                .execute()
                .value

            errorMessage = nil
        } catch {
            errorMessage = "Couldn't load your household. \(error.localizedDescription)"
        }
    }

    /// Changes the signed-in user's display name. Returns true if saved.
    func updateName(_ newName: String) async -> Bool {
        guard let userId else { return false }
        let trimmed = newName.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else {
            errorMessage = "Your name can't be empty."
            return false
        }
        do {
            try await supabase
                .from("profiles")
                .update(["full_name": trimmed])
                .eq("id", value: userId.uuidString)
                .execute()
            await reload()
            return true
        } catch {
            errorMessage = "Couldn't save your name. \(error.localizedDescription)"
            return false
        }
    }

    /// A roommate's display name, "You" for the current user,
    /// or "Unassigned" when there is no one.
    func name(for id: UUID?) -> String {
        guard let id else { return "Unassigned" }
        if id == userId { return "You" }
        return members.first { $0.id == id }?.fullName ?? "Former roommate"
    }

    /// Up to two initials for a name, used in place of a profile picture.
    static func initials(for name: String) -> String {
        let letters = name.split(separator: " ").prefix(2).compactMap(\.first)
        return letters.isEmpty ? "?" : String(letters).uppercased()
    }

    func signOut() async {
        do {
            try await supabase.auth.signOut()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
