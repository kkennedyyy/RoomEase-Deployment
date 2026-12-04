//
//  HubView.swift
//  RoomEase
//
//  Purpose:
//  Displays household information, current members,
//  and the invitation code used to invite new roommates.
//
//
//  Announcement functionality will be implemented later.
//

import SwiftUI

struct HubView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        List {

            // Display the current household
            Section("My Household") {
                Text(appState.household?.name ?? "Household")

                LabeledContent(
                    "Members",
                    value: "\(appState.members.count)"
                )
            }

            // Allow users to share their household invitation code
            Section("Invite Roommates") {
                if let code = appState.household?.inviteCode {

                    Text(code)
                        .font(.title2.bold())
                        .textSelection(.enabled)

                    ShareLink(
                        item: "Join my RoomEase household! Invitation code: \(code)"
                    ) {
                        Label(
                            "Share Invitation Code",
                            systemImage: "square.and.arrow.up"
                        )
                    }

                    Text("Roommates can enter this code when joining a household.")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                } else {
                    Text("No invitation code available.")
                }
            }

            // Display current household members
            Section("Roommates") {
                ForEach(appState.members) { member in
                    HStack {
                        Text(member.fullName)

                        if member.id == appState.userId {
                            Spacer()

                            Text("You")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }

            // TODO: Implement household announcements
            Section("Announcements") {
                Text("Coming Soon")
                    .foregroundStyle(.secondary)
            }

            // Display any household loading errors
            if let error = appState.errorMessage {
                Text(error)
                    .foregroundStyle(.red)
            }
        }
        .navigationTitle("Hub")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ProfileButton()
            }
        }

        // Retrieve updated household information
        .task {
            await appState.reload()
        }

        // Allow users to refresh the roommate list
        .refreshable {
            await appState.reload()
        }
    }
}
