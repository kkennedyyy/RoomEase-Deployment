//
//  ProfileButton.swift
//  RoomEase
//
//  The avatar button at the top of the screen.
//  Tapping it opens user's profile, where they can change
//  ^their name or sign out.
//  Add it to any screen's toolbar with:
//  .toolbar { ProfileButton() }
//
//  Created by Odom, Brice on 12/2/26.
//

import SwiftUI

struct ProfileButton: View {
    @Environment(AppState.self) private var appState
    @State private var showingProfile = false

    var body: some View {
        Button {
            showingProfile = true
        } label: {
            Text(AppState.initials(for: appState.profile?.fullName ?? ""))
                .font(.caption)
                .fontWeight(.bold)
                .foregroundStyle(Color.roomEasePrimary)
                .frame(width: 32, height: 32)
                .background(Color.roomEasePrimary.opacity(0.15), in: Circle())
        }
        .accessibilityLabel("Your profile")
        .sheet(isPresented: $showingProfile) {
            ProfileView()
        }
    }
}
