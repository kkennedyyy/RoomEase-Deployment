
//
//  ContentView.swift
//  RoomEase
//
//  Created by Gladney, Lauren on 10/19/26.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            VStack {
                Image(systemName: "house.fill")
                    .imageScale(.large)
                    .foregroundStyle(Color.roomEasePrimary)
               
                Text("Welcome to RoomEase!")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .multilineTextAlignment(.center)
                
                Text("Making shared living easier, one task at a time.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                
                // Temporary navigation to inventory tracking
                // until bottom navigation is implemented.
                NavigationLink {
                    InventoryView()
                } label: {
                    Label("Household Inventory", systemImage: "shippingbox")
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.roomEasePrimary)
                .padding(.top)
                
                NavigationLink {
                ChoresView()
                } label: {
                Label("Household Chores", systemImage: "checklist")
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.roomEasePrimary)
            }
            .padding()
            .toolbar {
                ProfileButton()
            }
        }
    }
}

#Preview {
    ContentView()
        .environment(AppState())
}
