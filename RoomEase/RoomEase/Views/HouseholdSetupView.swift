//
//  HouseholdSetupView.swift
//  RoomEase
//
//  Purpose:
//  Allows authenticated users to create a household or
//  join an existing household using an invitation code
//  Refreshes AppState after successful household setup
//
//

import SwiftUI
import Supabase

struct HouseholdSetupView: View {
    @Environment(AppState.self) private var appState

    @State private var name = ""
    @State private var code = ""
    @State private var error = ""
    @State private var busy = false

    var body: some View {
        NavigationStack {
            Form {

                // Create a new household
                Section("Create a Household") {
                    TextField("Household name", text: $name)

                    Button("Create Household") {
                        Task {
                            await setup(join: false)
                        }
                    }
                    .disabled(name.trimmingCharacters(
                        in: .whitespacesAndNewlines
                    ).isEmpty || busy)
                }

                // Join an existing household using an invitation code
                Section("Join a Household") {
                    TextField("Invitation code", text: $code)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)

                    Button("Join Household") {
                        Task {
                            await setup(join: true)
                        }
                    }
                    .disabled(code.trimmingCharacters(
                        in: .whitespacesAndNewlines
                    ).isEmpty || busy)
                }

                // Display loading status
                if busy {
                    ProgressView()
                }

                // Display household setup errors
                if !error.isEmpty {
                    Text(error)
                        .foregroundStyle(.red)
                }

                // Display errors from AppState
                if let message = appState.errorMessage {
                    Text(message)
                        .foregroundStyle(.red)
                }

                Button("Refresh Household") {
                    Task {
                        error = ""
                        await appState.reload()
                    }
                }
                .disabled(busy)

                // Allow the user to return to the login screen
                Button("Sign Out", role: .destructive) {
                    Task {
                        await appState.signOut()
                    }
                }
                .disabled(busy)
            }
            .navigationTitle("Household Setup")
            .tint(Color.roomEasePrimary)
        }
    }

    // Create or join a household using Supabase
    // then refresh the application state
    private func setup(join: Bool) async {
        guard !busy else { return }

        busy = true
        error = ""

        defer { busy = false }

        do {
            if join {

                // Join a household using its invitation code
                try await supabase
                    .rpc("join_household", params: [
                        "p_invite_code": code.trimmingCharacters(
                            in: .whitespacesAndNewlines
                        )
                    ])
                    .execute()

            } else {

                // Create a household and register its owner
                try await supabase
                    .rpc("create_household", params: [
                        "p_name": name.trimmingCharacters(
                            in: .whitespacesAndNewlines
                        )
                    ])
                    .execute()
            }

            // Reload household information so RootView
            // automatically navigates to ContentView
            await appState.reload()

            if appState.household == nil {
                error = "Unable to load household. Try refreshing."
            }

        } catch {
            self.error = error.localizedDescription
        }
    }
}
