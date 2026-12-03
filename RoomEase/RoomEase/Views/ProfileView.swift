//
//  ProfileView.swift
//  RoomEase
//
//  The signed-in user's profile: name, email, household, roommates
//  ^with options to change their name and sign out.
//  Created by Odom, Brice on 12/2/26.
//

import SwiftUI

struct ProfileView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var isSaving = false
    @State private var savedMessage: String?

    private var nameChanged: Bool {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        return !trimmed.isEmpty && trimmed != appState.profile?.fullName
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Spacer()
                        VStack(spacing: 8) {
                            Text(AppState.initials(for: appState.profile?.fullName ?? ""))
                                .font(.title)
                                .fontWeight(.bold)
                                .foregroundStyle(Color.roomEasePrimary)
                                .frame(width: 72, height: 72)
                                .background(Color.roomEasePrimary.opacity(0.15), in: Circle())
                            Text(appState.email ?? "")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                }

                Section("Display name") {
                    TextField("Your name", text: $name)
                        .textContentType(.name)
                    Button("Save Name") {
                        Task { await save() }
                    }
                    .disabled(!nameChanged || isSaving)
                }

                if let household = appState.household {
                    Section("Household") {
                        LabeledContent("Name", value: household.name)
                        LabeledContent("Your role", value: (appState.role ?? "member").capitalized)
                    }

                    Section("Roommates (\(appState.members.count))") {
                        ForEach(appState.members) { member in
                            Text(member.id == appState.userId ? "\(member.fullName) (You)" : member.fullName)
                        }
                    }
                }

                if let savedMessage {
                    Section {
                        Label(savedMessage, systemImage: "checkmark.circle")
                            .foregroundStyle(Color.roomEaseSuccess)
                    }
                }

                if let errorMessage = appState.errorMessage {
                    Section {
                        Label(errorMessage, systemImage: "exclamationmark.triangle")
                            .foregroundStyle(Color.roomEaseError)
                    }
                }

                Section {
                    Button("Sign Out", role: .destructive) {
                        Task {
                            await appState.signOut()
                            dismiss()
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear {
                name = appState.profile?.fullName ?? ""
            }
        }
    }

    private func save() async {
        savedMessage = nil
        isSaving = true
        defer { isSaving = false }
        if await appState.updateName(name) {
            savedMessage = "Name saved."
        }
    }
}

#Preview {
    ProfileView()
        .environment(AppState())
}
