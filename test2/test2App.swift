//
//  test2App.swift
//  test2
//
//  Created by const on 8/20/25.
//

import SwiftUI
import Network

@main
struct test2App: App {
    @StateObject private var builder = GameBuilder()
    @StateObject private var mpc = MPCManager()
    var body: some Scene {
        WindowGroup {
            ContentView()
                .onAppear {
                    LocalNetworkKickstarter.shared.start()
                    LocalNetworkProbe.shared.start()
                }
                .environmentObject(builder)
                .environmentObject(mpc)
        }
    }
}
