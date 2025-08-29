import SwiftUI
import MultipeerConnectivity

struct JoinGameView: View {
    @StateObject private var mpc = MPCManager()

    var body: some View {
        List {
            Section("Nearby Hosts") {
                if mpc.nearbyHosts.isEmpty {
                    Text("No games found")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(mpc.nearbyHosts, id: \.self) { peer in
                        Button(peer.displayName) {
                            mpc.invite(peer)
                        }
                    }
                }
            }
            if !mpc.connectedPeers.isEmpty {
                Section("Connected") {
                    ForEach(mpc.connectedPeers, id: \.self) { peer in
                        Text(peer.displayName)
                    }
                }
            }
        }
        .navigationTitle("Join Game")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Refresh") { mpc.startBrowsing() }
            }
        }
        .onAppear { mpc.startBrowsing() }
        .onDisappear { mpc.stopBrowsing() }
    }
}

#Preview {
    NavigationStack { JoinGameView() }
}


