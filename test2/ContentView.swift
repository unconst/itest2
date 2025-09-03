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
                // Probe toast
                ProbeBanner()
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
        .environmentObject(MPCManager())
}

// Lightweight banner to display Local Network probe events
private struct ProbeBanner: View {
    @State private var message: String? = nil
    @State private var isNoAuth: Bool = false
    @Environment(\.openURL) private var openURL
    var body: some View {
        Group {
            if let msg = message {
                VStack(alignment: .leading, spacing: 6) {
                    Text(msg)
                        .font(.caption)
                    if isNoAuth {
                        HStack(spacing: 12) {
                            Button("Open Settings") {
                                if let url = URL(string: UIApplication.openSettingsURLString) {
                                    openURL(url)
                                }
                            }
                            Button("Dismiss") { message = nil; isNoAuth = false }
                                .foregroundStyle(.secondary)
                        }
                        .font(.caption)
                    }
                }
                .padding(8)
                .frame(maxWidth: .infinity)
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .localNetworkProbeEvent)) { output in
            if let obj = output.object as? String {
                message = obj
                let lower = obj.lowercased()
                isNoAuth = lower.contains("noauth") || lower.contains("no auth") || lower.contains("-65555") || lower.contains("failed")
                if !isNoAuth {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3) { message = nil }
                }
            }
        }
        .padding(.horizontal)
    }
}
