import SwiftUI

struct GameTypeView: View {
    @EnvironmentObject private var builder: GameBuilder
    var body: some View {
        VStack(spacing: 24) {
            NavigationLink("Battle Royal") {
                CreateGameView(gameType: GameKind.battleRoyal.rawValue)
                    .onAppear { builder.kind = .battleRoyal }
            }
            .buttonStyle(.borderedProminent)

            NavigationLink("Domination") {
                CreateGameView(gameType: GameKind.domination.rawValue)
                    .onAppear { builder.kind = .domination }
            }
            .buttonStyle(.bordered)
        }
        .padding()
        .navigationTitle("Game Type")
    }
}

#Preview {
    NavigationStack {
        GameTypeView()
            .environmentObject(GameBuilder())
            .environmentObject(MPCManager())
    }
}


