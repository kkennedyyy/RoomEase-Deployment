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
            Image(systemName: "person.3.fill")
                .imageScale(.large)
                .foregroundStyle(.blue)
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
