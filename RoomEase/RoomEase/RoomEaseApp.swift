//
//  RoomEaseApp.swift
//  RoomEase
//
//  Created by Gladney, Lauren on 10/19/26.
//

import SwiftUI

@main
struct RoomEaseApp: App {
    @State private var appState = AppState()
    
    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appState)
        }
    }
}
