import SwiftUI
import MultipeerConnectivity

struct LobbyView: View {
    let game: Game
    private let players: [String] = ["bob"]
    @StateObject private var mpc = MPCManager()
    @State private var playerTeams: [String: Team] = [:]
    @State private var playerLives: [String: Int] = [:]
    @State private var playerStarting: [String: StartingLocation] = [:]

    var body: some View {
        List {
            Section("Connected") {
                ForEach(mpc.connectedPeers, id: \.self) { peer in
                    Text(peer.displayName)
                }
            }
            Section("Players") {
                ForEach(players, id: \.self) { player in
                    NavigationLink {
                        PlayerDetailView(
                            player: player,
                            team: Binding(
                                get: { playerTeams[player] },
                                set: { playerTeams[player] = $0 }
                            ),
                            lives: Binding(
                                get: { playerLives[player] ?? 0 },
                                set: { playerLives[player] = $0 }
                            ),
                            game: game,
                            starting: Binding(
                                get: { playerStarting[player] },
                                set: { newValue in
                                    if let newValue { playerStarting[player] = newValue }
                                    else { playerStarting.removeValue(forKey: player) }
                                }
                            )
                        )
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(player)
                                HStack(spacing: 8) {
                                    if let team = playerTeams[player] {
                                        Text(team.rawValue)
                                            .font(.caption)
                                            .bold()
                                            .foregroundStyle(team.color)
                                    }
                                    if let lives = playerLives[player] {
                                        Text("Lives: \(lives)")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    if let start = playerStarting[player] {
                                        Text(start.displayName)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                            Spacer()
                        }
                    }
                }
            }
        }
        .navigationTitle("Lobby")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink("Start Game") {
                    StartGameMapView(game: game)
                }
                .buttonStyle(.bordered)
            }
        }
        .onAppear { mpc.startHosting(gameId: game.id) }
        .onDisappear { mpc.stopHosting() }
    }
}


#Preview {
    NavigationStack {
        LobbyView(game: Game(kind: .battleRoyal, details: .battleRoyal(speed: 5, spawnTime: 0, gameTimeMinutes: 0, map: nil)))
    }
}


