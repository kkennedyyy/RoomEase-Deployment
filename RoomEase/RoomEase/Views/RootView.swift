//
//  RootView.swift
//  RoomEase
//
//  Decides what to show at launch: sign-in or app
//  Users stay signed in, so relaunch goes straight to app
//  Created by Odom, Brice on 12/2/26.
//

import SwiftUI

struct RootView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        Group {
            if appState.isLoading {
                ProgressView("Loading RoomEase…")
            } else if appState.userId == nil {
                AuthView()
                // Route to household setup (12/3-Kennedy)
            } else if appState.household == nil {
                HouseholdSetupView()
            }else {
                ContentView().id(appState.userId)
            }
        }
        .task {
            await appState.start()
        }
    }
}

#Preview {
    RootView()
        .environment(AppState())
}
