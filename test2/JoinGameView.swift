import SwiftUI
import MultipeerConnectivity

struct JoinGameView: View {
    @EnvironmentObject private var mpc: MPCManager
    @State private var goToLobby: Bool = false

    var body: some View {
        List {
            Section("Status") {
                Text(mpc.isBrowsing ? "Searching for nearby games" : "Not searching")
                    .foregroundStyle(mpc.isBrowsing ? .blue : .secondary)
            }
            Section("Nearby Hosts") {
                if mpc.nearbyHosts.isEmpty {
                    Text("No games found")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(mpc.nearbyHosts, id: \.self) { peer in
                        Button(action: { mpc.invite(peer) }) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(peer.displayName)
                                if let summary = mpc.summary(for: peer) {
                                    Text(summary)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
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
        .onAppear {
            // Browse-only for joiners to avoid joiner advertising
            mpc.startBrowsing()
        }
        .onDisappear { mpc.stopBrowsing() }
        .onChange(of: mpc.connectedPeers) { _ in
            goToLobby = !mpc.connectedPeers.isEmpty
        }
        .background(
            NavigationLink(destination: LobbyView(game: nil, isHost: false), isActive: $goToLobby) { EmptyView() }
                .hidden()
        )
    }
}

#Preview {
    NavigationStack { JoinGameView() }
        .environmentObject(MPCManager())
}




