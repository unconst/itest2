import SwiftUI
import MultipeerConnectivity

struct LobbyView: View {
    let game: Game?
    let isHost: Bool
    private let players: [String] = ["bob"]
    @EnvironmentObject private var mpc: MPCManager
    @State private var playerTeams: [String: Team] = [:]
    @State private var playerLives: [String: Int] = [:]
    @State private var playerStarting: [String: StartingLocation] = [:]
    @State private var navigateToStart: Bool = false
    @State private var showStartConfirm: Bool = false

    var body: some View {
        List {
            if isHost {
                Section("Status") {
                    HStack {
                        Text(mpc.isAdvertising ? "Advertising game to nearby devices" : "Not advertising")
                            .foregroundStyle(mpc.isAdvertising ? .green : .secondary)
                        Spacer()
                    }
                }
            }
            Section("Connected") {
                ForEach(mpc.connectedPeers, id: \.self) { peer in
                    Text(peer.displayName)
                }
            }
            if let game = mpc.currentGame ?? game {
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
        }
        .navigationTitle("Lobby")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if isHost, let game = mpc.currentGame ?? game {
                    Button("Start Game") { showStartConfirm = true }
                        .buttonStyle(.bordered)
                }
            }
        }
        .alert("Start the game?", isPresented: $showStartConfirm) {
            Button("Cancel", role: .cancel) {}
            Button("Start", role: .destructive) { mpc.broadcastStart() }
        } message: {
            Text("All connected players will be moved to the game.")
        }
        .onAppear {
            if isHost, let game = game {
                mpc.startHosting(game: game)
            }
            if !isHost {
                // For joiners, clear any stale start signal
                mpc.startSignalGameId = nil
            }
        }
        .onDisappear {
            if isHost {
                mpc.stopHosting()
            }
        }
        .onReceive(mpc.$currentGame) { _ in }
        .onReceive(mpc.$startSignalGameId) { id in
            guard let id, let g = mpc.currentGame ?? game, g.id == id else { return }
            navigateToStart = true
        }
        .background(
            Group {
                if let g = mpc.currentGame ?? game {
                    NavigationLink(destination: StartGameMapView(game: g), isActive: $navigateToStart) { EmptyView() }
                        .hidden()
                }
            }
        )
    }
}


#Preview {
    NavigationStack {
        LobbyView(game: Game(kind: .battleRoyal, details: .battleRoyal(speed: 5, spawnTime: 0, startTime: 0, gameTimeMinutes: 0, map: nil)), isHost: true)
            .environmentObject(MPCManager())
    }
}


