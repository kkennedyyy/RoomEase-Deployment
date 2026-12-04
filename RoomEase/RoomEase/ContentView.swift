
///
//  ContentView.swift
//  RoomEase
//
//  Created by Gladney, Lauren on 10/19/26.
//  Updated by Kennedy Poag on 12/3/2026
//
//  Purpose:
//  Provides main nav. for RoomEase
//  Original welcome screen was relocated to HomeView.swift


import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            NavigationStack {
                HomeView()
            }
            .tabItem {
                Label("Home", systemImage: "house")
            }
            
            NavigationStack {
                ExpensesView()
            }
            .tabItem {
                Label("Expenses", systemImage: "creditcard")
            }
            
            NavigationStack {
                CalendarView()
            }
            .tabItem {
                Label("Calendar", systemImage: "calendar")
            }
            
            NavigationStack {
                InventoryView()
            }
            .tabItem {
                Label("Stock", systemImage: "shippingbox")
            }
            NavigationStack {
                HubView()
            }
            .tabItem {
                Label("Hub", systemImage: "square.grid.2x2")
            }
        }
        .tint(Color.roomEasePrimary)
    }
}

