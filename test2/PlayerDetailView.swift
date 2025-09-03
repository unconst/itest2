import SwiftUI

struct PlayerDetailView: View {
    let player: String

    @Binding var team: Team?
    @Binding var lives: Int
    let game: Game
    @Binding var starting: StartingLocation?

    var body: some View {
        Form {
            Section("Player") {
                Text(player)
            }
            Section("Settings") {
                Picker("Team", selection: $team) {
                    Text("None").tag(Optional<Team>.none)
                    ForEach(Team.allCases, id: \.self) { t in
                        Text(t.rawValue).tag(Optional(t))
                    }
                }
                Stepper(value: $lives, in: 0...99) {
                    HStack {
                        Text("Lives")
                        Spacer()
                        Text("\(lives)")
                    }
                }
                Picker("Spawn", selection: $starting) {
                    ForEach(options(), id: \.self) { opt in
                        Text(opt.displayName).tag(Optional(opt))
                    }
                }
            }
        }
        .navigationTitle("Player")
        .onAppear {
            if starting == nil {
                starting = options().first
            }
        }
    }

    private func options() -> [StartingLocation] {
        var opts: [StartingLocation] = []
        switch game.details {
        case .battleRoyal(let speed, _, _, _, let map):
            _ = speed // unused; just pattern binding
            if map != nil { opts.append(.map) }
        case .domination(let locations, _, _, _, let map, let redSpawn, let blueSpawn, let sites):
            _ = locations // unused; just pattern binding
            if map != nil { opts.append(.map) }
            if redSpawn != nil { opts.append(.redSpawn) }
            if blueSpawn != nil { opts.append(.blueSpawn) }
            for (idx, s) in sites.enumerated() where s != nil {
                opts.append(.site(index: idx))
            }
        }
        return opts
    }
}

#Preview {
    NavigationStack {
        PlayerDetailView(player: "bob", team: .constant(.red), lives: .constant(3), game: Game(kind: .battleRoyal, details: .battleRoyal(speed: 5, spawnTime: 0, startTime: 0, gameTimeMinutes: 0, map: nil)), starting: .constant(nil))
    }
    .environmentObject(MPCManager())
}


