//
//  ContentView.swift
//  test2
//
//  Created by const on 8/20/25.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                NavigationLink("Create Game") {
                    GameTypeView()
                }
                .buttonStyle(.borderedProminent)
                NavigationLink("Join Game") {
                    JoinGameView()
                }
                .buttonStyle(.bordered)
            }
            .padding()
            .navigationTitle("Home")
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(GameBuilder())
}
