//
//  ContentView.swift
//  RoomEase
//
//  Created by Gladney, Lauren on 10/19/26.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack {
            Image(systemName: "house.fill")
                .imageScale(.large)
                .foregroundStyle(Color.roomEasePrimary)
            Text("Welcome to RoomEase!")
                .font(.largeTitle)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)
        }
        .padding()
    }
}

#Preview {
    ContentView()
}
